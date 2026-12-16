import 'dart:async';

import 'package:flutter/services.dart';
import 'package:meloa/core/error/app_exception.dart';
import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/fs/file_system_adapter.dart';
import 'package:meloa/core/lifecycle/app_lifecycle_coordinator.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/core/server/local_asset_server.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/editor/data/editor_bridge.dart';
import 'package:meloa/features/editor/domain/editor_constants.dart';
import 'package:meloa/features/editor/domain/editor_models.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'editor_controller.g.dart';

/// 管理当前打开 Markdown 文档的读写, 防抖自动保存与切后台刷盘状态
@Riverpod(keepAlive: true)
class EditorController extends _$EditorController {
  StreamSubscription<EditorBridgeEvent>? _eventSub;
  VoidCallback? _unregisterBackgroundFlush;
  Timer? _autoSaveTimer;
  Future<bool>? _inFlightSave;

  @override
  EditorDocumentState build() {
    _eventSub = ref
        .read(editorBridgeProvider)
        .events
        .listen(_handleBridgeEvent);
    _unregisterBackgroundFlush = ref
        .read(appLifecycleCoordinatorProvider)
        .registerBackgroundFlushHook(_flushBeforeBackground);

    ref.onDispose(() {
      _autoSaveTimer?.cancel();
      _autoSaveTimer = null;
      unawaited(_eventSub?.cancel());
      _eventSub = null;
      _unregisterBackgroundFlush?.call();
      _unregisterBackgroundFlush = null;
    });

    return const EditorDocumentState();
  }

  /// 读取磁盘文档并注入单实例 WebView, 开启自动保存时先静默刷盘当前脏文档
  Future<bool> openFile(String filePath) async {
    final normalizedPath = p.canonicalize(filePath);
    if (state.filePath == normalizedPath && !state.isLoading) {
      await ref.read(editorBridgeProvider).focus();
      return true;
    }

    if (state.hasDocument &&
        state.isDirty &&
        ref.read(settingsControllerProvider).autoSaveEnabled) {
      final flushed = await saveNow();
      if (!flushed) {
        return false;
      }
    }

    _autoSaveTimer?.cancel();
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final markdown = await ref
          .read(fileSystemAdapterProvider)
          .readText(normalizedPath);
      if (!ref.mounted) {
        return false;
      }
      state = EditorDocumentState(filePath: normalizedPath);
      await ref
          .read(editorBridgeProvider)
          .loadDocument(
            EditorLoadPayload(
              docId: normalizedPath,
              markdown: markdown,
              assetServerBaseUrl: ref.read(localAssetServerProvider).baseUrl,
            ),
          );
      return true;
    } catch (error, stackTrace) {
      ref
          .read(appLoggerProvider)
          .error(
            '打开文档失败: $normalizedPath',
            error: error,
            stackTrace: stackTrace,
          );
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: AppExceptionMapper.toUserMessage(error),
        );
      }
      AppNotifier.showException(error);
      return false;
    }
  }

  /// 立即将当前编辑区正文落盘, 并发触发时复用进行中的保存任务
  Future<bool> saveNow({bool showFeedback = false}) {
    final activeSave = _inFlightSave;
    if (activeSave != null) {
      return activeSave;
    }
    if (!state.hasDocument) {
      return Future.value(true);
    }
    if (!state.isDirty) {
      if (showFeedback) {
        AppNotifier.showInfo('文档已是最新');
      }
      return Future.value(true);
    }

    final future = _performSave(showFeedback: showFeedback);
    _inFlightSave = future;
    future.whenComplete(() {
      if (identical(_inFlightSave, future)) {
        _inFlightSave = null;
      }
    });
    return future;
  }

  /// 关闭当前文档并回到空态, 同时清空常驻 WebView 内容防止残余脏事件
  Future<void> closeDocument() async {
    _autoSaveTimer?.cancel();
    state = const EditorDocumentState();
    await ref
        .read(editorBridgeProvider)
        .loadDocument(
          EditorLoadPayload(
            docId: '',
            markdown: '',
            assetServerBaseUrl: ref.read(localAssetServerProvider).baseUrl,
          ),
        );
  }

  Future<void> _flushBeforeBackground() async {
    if (!ref.mounted || !state.hasDocument || !state.isDirty) {
      return;
    }
    if (!ref.read(settingsControllerProvider).autoSaveEnabled) {
      return;
    }
    await saveNow();
  }

  Future<bool> _performSave({required bool showFeedback}) async {
    _autoSaveTimer?.cancel();
    final targetPath = state.filePath;
    if (targetPath == null) {
      return true;
    }

    state = state.copyWith(isSaving: true, errorMessage: null);

    try {
      final snapshot = await ref.read(editorBridgeProvider).getMarkdown();
      if (!ref.mounted) {
        return false;
      }
      if (snapshot == null ||
          snapshot.docId != targetPath ||
          state.filePath != targetPath) {
        if (state.filePath == targetPath) {
          state = state.copyWith(isSaving: false);
        }
        return false;
      }

      await ref
          .read(fileSystemAdapterProvider)
          .writeText(targetPath, snapshot.markdown);
      if (!ref.mounted || state.filePath != targetPath) {
        return true;
      }

      final stillDirty = state.revision > snapshot.revision;
      state = state.copyWith(
        isSaving: false,
        isDirty: stillDirty,
        lastSavedAt: DateTime.now(),
        errorMessage: null,
      );

      if (stillDirty && ref.read(settingsControllerProvider).autoSaveEnabled) {
        _scheduleAutoSave();
      }
      if (showFeedback) {
        AppNotifier.showSuccess('已保存 ${state.fileName}');
      }
      return true;
    } catch (error, stackTrace) {
      ref
          .read(appLoggerProvider)
          .error('保存文档失败: $targetPath', error: error, stackTrace: stackTrace);
      if (ref.mounted && state.filePath == targetPath) {
        state = state.copyWith(
          isSaving: false,
          errorMessage: AppExceptionMapper.toUserMessage(error),
        );
      }
      AppNotifier.showException(error);
      return false;
    }
  }

  void _handleBridgeEvent(EditorBridgeEvent event) {
    if (!ref.mounted) {
      return;
    }
    switch (event) {
      case EditorReadyEvent():
        break;
      case EditorDocChangedEvent(:final docId, :final revision):
        if (docId != state.filePath) {
          return;
        }
        state = state.copyWith(
          isDirty: true,
          revision: revision,
          errorMessage: null,
        );
        if (ref.read(settingsControllerProvider).autoSaveEnabled) {
          _scheduleAutoSave();
        }
      case EditorShortcutEvent(:final action):
        if (action == EditorShortcutAction.save) {
          unawaited(saveNow(showFeedback: true));
        }
      case EditorOpenExternalLinkEvent(:final url):
        unawaited(Clipboard.setData(ClipboardData(text: url)));
        AppNotifier.showInfo('已复制外链地址: $url');
      case EditorErrorEvent(:final message):
        ref.read(appLoggerProvider).warning('前端编辑器上报异常: $message');
        AppNotifier.showError(message);
    }
  }

  void _scheduleAutoSave() {
    _autoSaveTimer?.cancel();
    final delayMs = ref.read(settingsControllerProvider).autoSaveDelayMs;
    _autoSaveTimer = Timer(
      Duration(milliseconds: delayMs),
      () => unawaited(saveNow()),
    );
  }
}
