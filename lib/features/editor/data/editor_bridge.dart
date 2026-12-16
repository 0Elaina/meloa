import 'dart:async';
import 'dart:convert';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/features/editor/domain/editor_constants.dart';
import 'package:meloa/features/editor/domain/editor_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'editor_bridge.g.dart';

/// 管理全局单实例 WebView 与 Dart 之间的双向强类型通信
final class EditorBridge {
  EditorBridge(this._logger);

  static const Duration _readyWaitTimeout = Duration(seconds: 15);

  final AppLogger _logger;
  final StreamController<EditorBridgeEvent> _eventsController =
      StreamController<EditorBridgeEvent>.broadcast();

  InAppWebViewController? _controller;
  bool _isReady = false;
  EditorLoadPayload? _pendingLoad;
  Completer<bool>? _pendingLoadCompleter;
  EditorThemePayload? _pendingTheme;

  Stream<EditorBridgeEvent> get events => _eventsController.stream;

  bool get isReady => _isReady;

  /// 绑定 WebView 控制器并注册 JS 上行事件通道
  void attach(InAppWebViewController controller) {
    _controller = controller;
    _isReady = false;
    controller.addJavaScriptHandler(
      handlerName: EditorBridgeConstants.jsHandlerName,
      callback: _handleJsMessage,
    );
  }

  /// 仅解绑匹配的控制器实例, 避免新旧 WebView 切换误卸
  void detach(InAppWebViewController controller) {
    if (!identical(_controller, controller)) {
      return;
    }
    _controller = null;
    _isReady = false;
    _completePendingLoad(false);
  }

  /// 向前端注入目标文档并等待渲染确认, 未就绪时挂起等待首帧 ready
  Future<bool> loadDocument(EditorLoadPayload payload) async {
    _completePendingLoad(false);
    if (!_isReady || _controller == null) {
      final completer = Completer<bool>();
      _pendingLoad = payload;
      _pendingLoadCompleter = completer;
      return completer.future.timeout(
        _readyWaitTimeout,
        onTimeout: () {
          if (identical(_pendingLoadCompleter, completer)) {
            _pendingLoad = null;
            _pendingLoadCompleter = null;
          }
          _logger.error('等待编辑器 WebView 就绪超时');
          return false;
        },
      );
    }
    return _dispatchLoadDocument(payload);
  }

  /// 同步外壳主题与排版变量到前端, 同时缓存供重载恢复
  Future<void> applyTheme(EditorThemePayload payload) async {
    _pendingTheme = payload;
    if (!_isReady || _controller == null) {
      return;
    }
    await _invokeJs('applyTheme', payload.toJson());
  }

  /// 切换前端编辑器只读冻结态 (用于切文档加载期间防止旧文档继续输入)
  Future<void> setReadonly(bool readonly) async {
    if (!_isReady || _controller == null) {
      return;
    }
    await _controller!.evaluateJavascript(
      source:
          'window.${EditorBridgeConstants.jsBridgeGlobal}?.setReadonly($readonly);',
    );
  }

  /// 向前端编辑器派发标准编辑命令 (撤销, 重做, 剪切, 复制, 全选)
  Future<void> execCommand(EditorEditCommand command) async {
    if (!_isReady || _controller == null) {
      return;
    }
    await _controller!.evaluateJavascript(
      source:
          'window.${EditorBridgeConstants.jsBridgeGlobal}?.execCommand(${jsonEncode(command.name)});',
    );
  }

  /// 将输入焦点切入前端编辑器画布
  Future<void> focus() async {
    if (!_isReady || _controller == null) {
      return;
    }
    await _controller!.evaluateJavascript(
      source: 'window.${EditorBridgeConstants.jsBridgeGlobal}?.focus();',
    );
  }

  /// 按需从前端拉取当前权威 Markdown 快照
  Future<EditorMarkdownSnapshot?> getMarkdown() async {
    if (!_isReady || _controller == null) {
      return null;
    }
    try {
      final raw = await _controller!.evaluateJavascript(
        source:
            'JSON.stringify(window.${EditorBridgeConstants.jsBridgeGlobal}?.getMarkdown() ?? null)',
      );
      if (raw is String && raw.isNotEmpty && raw != 'null') {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return EditorMarkdownSnapshot.fromJson(
            Map<String, Object?>.from(decoded),
          );
        }
      }
      if (raw is Map) {
        return EditorMarkdownSnapshot.fromJson(Map<String, Object?>.from(raw));
      }
    } catch (error, stackTrace) {
      _logger.error(
        '拉取编辑器 Markdown 快照失败',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return null;
  }

  void dispose() {
    _controller = null;
    _isReady = false;
    _completePendingLoad(false);
    unawaited(_eventsController.close());
  }

  Future<bool> _dispatchLoadDocument(EditorLoadPayload payload) async {
    final controller = _controller;
    if (controller == null) {
      return false;
    }
    try {
      final result = await controller.callAsyncJavaScript(
        functionBody:
            'const api = window.${EditorBridgeConstants.jsBridgeGlobal}; '
            'if (!api) return false; '
            'return await api.loadDocument(payload);',
        arguments: {'payload': payload.toJson()},
      );
      if (result == null || result.error != null) {
        _logger.error('前端 loadDocument 执行异常: ${result?.error}');
        return false;
      }
      return result.value == true;
    } catch (error, stackTrace) {
      _logger.error(
        '调用前端 loadDocument 失败',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<void> _invokeJs(String method, Map<String, Object?> payload) async {
    try {
      await _controller?.evaluateJavascript(
        source:
            'window.${EditorBridgeConstants.jsBridgeGlobal}?.$method(${jsonEncode(payload)});',
      );
    } catch (error, stackTrace) {
      _logger.error(
        '调用前端桥接方法失败: $method',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Object? _handleJsMessage(List<dynamic> args) {
    if (args.isEmpty) {
      return null;
    }
    final raw = args.first;
    try {
      final Map<String, Object?>? map = switch (raw) {
        Map<dynamic, dynamic> m => Map<String, Object?>.from(m),
        String s => switch (jsonDecode(s)) {
          Map<dynamic, dynamic> m => Map<String, Object?>.from(m),
          _ => null,
        },
        _ => null,
      };
      if (map == null) {
        return null;
      }

      final event = EditorBridgeEvent.fromJson(map);
      if (event is EditorReadyEvent) {
        unawaited(_flushPendingOnReady());
      }
      if (!_eventsController.isClosed) {
        _eventsController.add(event);
      }
    } catch (error, stackTrace) {
      _logger.warning('忽略格式异常的编辑器桥接消息', error: error, stackTrace: stackTrace);
    }
    return null;
  }

  Future<void> _flushPendingOnReady() async {
    _isReady = true;
    if (_pendingTheme != null) {
      await _invokeJs('applyTheme', _pendingTheme!.toJson());
    }
    final pendingLoad = _pendingLoad;
    final pendingCompleter = _pendingLoadCompleter;
    _pendingLoad = null;
    _pendingLoadCompleter = null;
    if (pendingLoad != null) {
      final ok = await _dispatchLoadDocument(pendingLoad);
      if (pendingCompleter != null && !pendingCompleter.isCompleted) {
        pendingCompleter.complete(ok);
      }
    }
  }

  void _completePendingLoad(bool result) {
    final completer = _pendingLoadCompleter;
    _pendingLoad = null;
    _pendingLoadCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
  }
}

/// 全局共享的单实例编辑器桥接层
@Riverpod(keepAlive: true)
EditorBridge editorBridge(Ref ref) {
  final bridge = EditorBridge(ref.watch(appLoggerProvider));
  ref.onDispose(bridge.dispose);
  return bridge;
}
