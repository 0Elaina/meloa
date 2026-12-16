import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meloa/core/error/app_exception.dart';
import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/fs/file_system_adapter.dart';
import 'package:meloa/core/lifecycle/app_lifecycle_coordinator.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/core/server/local_asset_server.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/editor/data/editor_bridge.dart';
import 'package:meloa/features/editor/domain/editor_models.dart';
import 'package:meloa/features/workspace/data/recent_files_repository.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'editor_controller.g.dart';

/// 管理当前打开 Markdown 文档的读写, 串行自动保存, 外部冲突保护与切后台刷盘
@Riverpod(keepAlive: true)
class EditorController extends _$EditorController {
  static const int _maxSaveDrainPasses = 5;

  StreamSubscription<EditorBridgeEvent>? _eventSub;
  VoidCallback? _unregisterBackgroundFlush;
  Timer? _autoSaveTimer;
  Future<bool>? _inFlightSave;
  bool _isOpening = false;
  bool _autoSavePaused = false;
  int _savedRevision = 0;
  DateTime? _diskModifiedAt;

  @override
  EditorDocumentState build() {
    _eventSub = ref
        .read(editorBridgeProvider)
        .events
        .listen(_handleBridgeEvent);
    _unregisterBackgroundFlush = ref
        .read(appLifecycleCoordinatorProvider)
        .registerBackgroundFlushHook(_flushBeforeBackground);
    ref.listen(
      settingsControllerProvider.select(
        (s) => (s.autoSaveEnabled, s.autoSaveDelayMs),
      ),
      (_, next) {
        final (enabled, _) = next;
        if (!enabled) {
          _autoSaveTimer?.cancel();
          _autoSaveTimer = null;
          return;
        }
        if (state.hasDocument && state.isDirty && !state.hasExternalConflict) {
          _scheduleAutoSave();
        }
      },
    );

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

  /// 读取磁盘文档并确认前端渲染成功后再提交文档身份, 失败时保留原状态
  Future<bool> openFile(String filePath, {bool forceReload = false}) async {
    if (_isOpening) {
      return false;
    }

    final normalizedPath = p.canonicalize(filePath);
    if (!forceReload && state.filePath == normalizedPath && !state.isLoading) {
      await ref.read(editorBridgeProvider).focus();
      return true;
    }

    _isOpening = true;
    _autoSaveTimer?.cancel();
    final previousState = state;
    final bridge = ref.read(editorBridgeProvider);
    var shouldUnfreeze = previousState.hasDocument;

    try {
      if (previousState.hasDocument) {
        await bridge.setReadonly(true);
      }

      if (!forceReload &&
          previousState.hasDocument &&
          !previousState.hasExternalConflict &&
          ref.read(settingsControllerProvider).autoSaveEnabled &&
          await hasUnsavedChanges()) {
        final flushed = await _drainSave(
          showFeedback: false,
          forceOverwrite: false,
        );
        if (!flushed) {
          return false;
        }
      }

      state = state.copyWith(isLoading: true, errorMessage: null);

      final fs = ref.read(fileSystemAdapterProvider);
      final markdown = await fs.readText(normalizedPath);
      final diskMtime = await fs.lastModified(normalizedPath);
      final loaded = await bridge.loadDocument(
        EditorLoadPayload(
          docId: normalizedPath,
          markdown: markdown,
          assetServerBaseUrl: ref.read(localAssetServerProvider).baseUrl,
        ),
      );
      if (!ref.mounted) {
        return false;
      }
      if (!loaded) {
        state = previousState.copyWith(
          isLoading: false,
          errorMessage: '编辑器渲染文档失败',
        );
        AppNotifier.showError('文档加载失败, 已保留原状态');
        return false;
      }

      shouldUnfreeze = false;
      _savedRevision = 0;
      _diskModifiedAt = diskMtime;
      state = EditorDocumentState(filePath: normalizedPath);
      unawaited(
        ref.read(recentFilesRepositoryProvider).recordOpened(normalizedPath),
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
        state = previousState.copyWith(
          isLoading: false,
          errorMessage: AppExceptionMapper.toUserMessage(error),
        );
      }
      AppNotifier.showException(error);
      return false;
    } finally {
      if (shouldUnfreeze && ref.mounted) {
        await bridge.setReadonly(false);
      }
      _isOpening = false;
    }
  }

  /// 放弃本地未落盘改动并重新加载当前磁盘版本
  Future<bool> reloadFromDisk() {
    final currentPath = state.filePath;
    if (currentPath == null) {
      return Future.value(false);
    }
    return openFile(currentPath, forceReload: true);
  }

  /// 临时暂停自动保存定时器 (用于放弃修改确认弹窗期间防止后台落盘)
  void pauseAutoSave() {
    _autoSavePaused = true;
    _autoSaveTimer?.cancel();
    _autoSaveTimer = null;
  }

  /// 恢复自动保存定时器 (若文档仍脏且开启自动保存则重新排期)
  void resumeAutoSave() {
    _autoSavePaused = false;
    if (!ref.mounted ||
        !state.hasDocument ||
        !state.isDirty ||
        state.hasExternalConflict) {
      return;
    }
    if (ref.read(settingsControllerProvider).autoSaveEnabled) {
      _scheduleAutoSave();
    }
  }

  /// 结合前端实时版本号判断是否存在未落盘修改, 避免异步事件未到达时误判
  Future<bool> hasUnsavedChanges() async {
    if (!state.hasDocument) {
      return false;
    }
    if (state.isDirty) {
      return true;
    }
    final bridge = ref.read(editorBridgeProvider);
    if (!bridge.isReady) {
      return false;
    }
    final snapshot = await bridge.getMarkdown();
    if (!ref.mounted || snapshot == null || snapshot.docId != state.filePath) {
      return false;
    }
    if (snapshot.revision > _savedRevision) {
      state = state.copyWith(isDirty: true, revision: snapshot.revision);
      return true;
    }
    return false;
  }

  /// 串行将最新正文落盘: 写盘期间若有新版本修改则追加补写, 确保返回 true 时最新内容已落盘
  Future<bool> saveNow({
    bool showFeedback = false,
    bool forceOverwrite = false,
  }) async {
    if (_isOpening) {
      return false;
    }
    return _drainSave(
      showFeedback: showFeedback,
      forceOverwrite: forceOverwrite,
    );
  }

  Future<bool> _drainSave({
    required bool showFeedback,
    required bool forceOverwrite,
  }) async {
    final targetPath = state.filePath;
    if (targetPath == null) {
      return true;
    }

    for (var pass = 0; pass < _maxSaveDrainPasses; pass++) {
      final activeSave = _inFlightSave;
      if (activeSave != null) {
        final prevOk = await activeSave;
        if (!prevOk || !ref.mounted || state.filePath != targetPath) {
          return false;
        }
        if (!forceOverwrite && !await hasUnsavedChanges()) {
          return true;
        }
      }

      final dirty = forceOverwrite || await hasUnsavedChanges();
      if (!dirty) {
        if (showFeedback && pass == 0) {
          AppNotifier.showInfo('文档已是最新');
        }
        return true;
      }

      late final Future<bool> currentSave;
      currentSave =
          _performSave(
            targetPath: targetPath,
            showFeedback: showFeedback,
            forceOverwrite: forceOverwrite,
          ).whenComplete(() {
            if (identical(_inFlightSave, currentSave)) {
              _inFlightSave = null;
            }
          });
      _inFlightSave = currentSave;

      final ok = await currentSave;
      if (!ok || !ref.mounted || state.filePath != targetPath) {
        return false;
      }
      if (!state.isDirty) {
        return true;
      }
    }

    return !state.isDirty;
  }

  /// 关闭当前文档并回到空态, 同时销毁前端旧编辑器实例彻底隔离状态
  Future<void> closeDocument() async {
    if (_isOpening) {
      return;
    }
    _autoSaveTimer?.cancel();
    _savedRevision = 0;
    _diskModifiedAt = null;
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
    if (!ref.mounted || !state.hasDocument || state.hasExternalConflict) {
      return;
    }
    if (!ref.read(settingsControllerProvider).autoSaveEnabled) {
      return;
    }
    if (await hasUnsavedChanges()) {
      await saveNow();
    }
  }

  Future<bool> _performSave({
    required String targetPath,
    required bool showFeedback,
    required bool forceOverwrite,
  }) async {
    _autoSaveTimer?.cancel();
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

      final fs = ref.read(fileSystemAdapterProvider);
      if (!forceOverwrite && _diskModifiedAt != null) {
        final currentMtime = await fs.lastModified(targetPath);
        if (!ref.mounted || state.filePath != targetPath) {
          return false;
        }
        if (currentMtime != null && currentMtime != _diskModifiedAt) {
          _autoSaveTimer?.cancel();
          state = state.copyWith(isSaving: false, hasExternalConflict: true);
          return false;
        }
      }

      await fs.writeText(targetPath, snapshot.markdown);
      final latestMtime = await fs.lastModified(targetPath);
      if (!ref.mounted || state.filePath != targetPath) {
        return true;
      }

      _diskModifiedAt = latestMtime ?? _diskModifiedAt;
      _savedRevision = snapshot.revision;
      final stillDirty = state.revision > _savedRevision;
      state = state.copyWith(
        isSaving: false,
        isDirty: stillDirty,
        hasExternalConflict: false,
        lastSavedAt: DateTime.now(),
        errorMessage: null,
      );

      if (stillDirty && ref.read(settingsControllerProvider).autoSaveEnabled) {
        _scheduleAutoSave();
      }
      if (showFeedback && !stillDirty) {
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
        if (_isOpening || docId != state.filePath) {
          return;
        }
        state = state.copyWith(
          isDirty: true,
          revision: revision,
          errorMessage: null,
        );
        if (ref.read(settingsControllerProvider).autoSaveEnabled &&
            !state.hasExternalConflict) {
          _scheduleAutoSave();
        }
      case EditorShortcutEvent():
        // 全局快捷键统一由宿主页面结合上下文分发, 避免与菜单/弹窗动作重复触发
        break;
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
    if (_autoSavePaused) {
      return;
    }
    final settings = ref.read(settingsControllerProvider);
    if (!settings.autoSaveEnabled) {
      return;
    }
    _autoSaveTimer = Timer(
      Duration(milliseconds: settings.autoSaveDelayMs),
      () {
        if (!ref.mounted ||
            _autoSavePaused ||
            !ref.read(settingsControllerProvider).autoSaveEnabled) {
          return;
        }
        unawaited(saveNow());
      },
    );
  }
}
