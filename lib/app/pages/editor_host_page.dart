import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/desktop_menu_bar.dart';
import 'package:meloa/app/widgets/desktop_title_bar.dart';
import 'package:meloa/app/widgets/editor_empty_state.dart';
import 'package:meloa/app/widgets/meloa_brand_mark.dart';
import 'package:meloa/app/widgets/shortcuts_dialog.dart';
import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/lifecycle/app_lifecycle_coordinator.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/editor/data/editor_bridge.dart';
import 'package:meloa/features/editor/domain/editor_constants.dart';
import 'package:meloa/features/editor/domain/editor_models.dart';
import 'package:meloa/features/editor/presentation/editor_controller.dart';
import 'package:meloa/features/editor/presentation/editor_file_actions.dart';
import 'package:meloa/features/editor/presentation/editor_webview.dart';
import 'package:meloa/features/settings/presentation/settings_entry.dart';
import 'package:meloa/features/settings/presentation/settings_shell.dart';
import 'package:window_manager/window_manager.dart';

/// 空态起步的单文档编辑器宿主页面, 首次打开文档后懒挂载并常驻复用唯一 WebView
class EditorHostPage extends ConsumerStatefulWidget {
  const EditorHostPage({super.key});

  @override
  ConsumerState<EditorHostPage> createState() => _EditorHostPageState();
}

class _EditorHostPageState extends ConsumerState<EditorHostPage> {
  static const double _fontSizeStep = 2.0;

  bool _webViewMounted = false;
  VoidCallback? _unregisterBeforeClose;
  StreamSubscription<EditorBridgeEvent>? _bridgeEventSub;

  @override
  void initState() {
    super.initState();
    _unregisterBeforeClose = ref
        .read(appLifecycleCoordinatorProvider)
        .registerBeforeCloseHook(_handleBeforeClose);
    _bridgeEventSub = ref.read(editorBridgeProvider).events.listen((event) {
      if (event is EditorShortcutEvent && mounted) {
        _dispatchShortcut(event.action);
      }
    });
  }

  @override
  void dispose() {
    _unregisterBeforeClose?.call();
    _unregisterBeforeClose = null;
    unawaited(_bridgeEventSub?.cancel());
    _bridgeEventSub = null;
    super.dispose();
  }

  Future<bool> _handleBeforeClose() async {
    if (!mounted) {
      return true;
    }
    return EditorFileActions.confirmCanLeaveDocument(context, ref);
  }

  void _dispatchShortcut(EditorShortcutAction action) {
    final editorState = ref.read(editorControllerProvider);
    final busy = editorState.isLoading;
    switch (action) {
      case EditorShortcutAction.save:
        if (!busy && editorState.hasDocument && !editorState.isSaving) {
          _saveFile();
        }
      case EditorShortcutAction.newFile:
        if (!busy) {
          _createFile();
        }
      case EditorShortcutAction.openFile:
        if (!busy) {
          _openFile();
        }
      case EditorShortcutAction.closeDocument:
        if (!busy && editorState.hasDocument) {
          _closeFile();
        }
      case EditorShortcutAction.openSettings:
        _openSettings();
      case EditorShortcutAction.zoomIn:
        _adjustFontSize(_fontSizeStep);
      case EditorShortcutAction.zoomOut:
        _adjustFontSize(-_fontSizeStep);
      case EditorShortcutAction.zoomReset:
        _resetFontSize();
    }
  }

  void _openFile() {
    unawaited(EditorFileActions.pickAndOpenFile(context, ref));
  }

  void _openRecentFile(String filePath) {
    unawaited(EditorFileActions.openRecentFile(context, ref, filePath));
  }

  void _createFile() {
    unawaited(EditorFileActions.createAndOpenNewFile(context, ref));
  }

  void _saveFile() {
    unawaited(EditorFileActions.saveCurrentDocument(context, ref));
  }

  void _reloadFromMenu() {
    unawaited(EditorFileActions.reloadCurrentDocument(context, ref));
  }

  void _reloadFile() {
    unawaited(ref.read(editorControllerProvider.notifier).reloadFromDisk());
  }

  void _overwriteFile() {
    unawaited(
      ref
          .read(editorControllerProvider.notifier)
          .saveNow(showFeedback: true, forceOverwrite: true),
    );
  }

  void _closeFile() {
    unawaited(EditorFileActions.closeCurrentDocument(context, ref));
  }

  void _openSettings([
    SettingsCategory category = SettingsCategory.appearance,
  ]) {
    unawaited(showMeloaSettings(context, initialCategory: category));
  }

  void _execEditCommand(EditorEditCommand command) {
    unawaited(ref.read(editorBridgeProvider).execCommand(command));
  }

  void _adjustFontSize(double delta) {
    unawaited(
      ref
          .read(settingsControllerProvider.notifier)
          .update((s) => s.copyWith(fontSize: s.fontSize + delta)),
    );
  }

  void _resetFontSize() {
    unawaited(
      ref
          .read(settingsControllerProvider.notifier)
          .update(
            (s) => s.copyWith(fontSize: AppSettingsBounds.defaultFontSize),
          ),
    );
  }

  Future<void> _openDataDir() async {
    final dataDir = ref.read(appPathsProvider).dataDir.path;
    try {
      await Process.start('explorer.exe', [dataDir]);
    } catch (_) {
      AppNotifier.showError('无法打开数据目录: $dataDir');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorControllerProvider);
    final tokens = context.meloaTokens;
    if (editorState.hasDocument || editorState.isLoading) {
      _webViewMounted = true;
    }

    final body = _buildCanvas(editorState);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.save),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.newFile),
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.openFile),
        const SingleActivator(LogicalKeyboardKey.keyW, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.closeDocument),
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.openSettings),
        const SingleActivator(LogicalKeyboardKey.equal, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.zoomIn),
        const SingleActivator(LogicalKeyboardKey.minus, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.zoomOut),
        const SingleActivator(LogicalKeyboardKey.digit0, control: true): () =>
            _dispatchShortcut(EditorShortcutAction.zoomReset),
      },
      child: Focus(
        autofocus: true,
        child: Platform.isWindows
            ? Scaffold(
                body: Column(
                  children: [
                    DesktopTitleBar(
                      backgroundColor: tokens.sidebarBackground,
                      showBottomBorder: true,
                      menuBar: DesktopMenuBar(
                        onNewFile: _createFile,
                        onOpenFile: _openFile,
                        onOpenRecentFile: _openRecentFile,
                        onSaveFile: _saveFile,
                        onReloadFile: _reloadFromMenu,
                        onCloseFile: _closeFile,
                        onOpenSettings: _openSettings,
                        onExitApp: () => unawaited(windowManager.close()),
                        onEditCommand: _execEditCommand,
                        onZoomIn: () => _adjustFontSize(_fontSizeStep),
                        onZoomOut: () => _adjustFontSize(-_fontSizeStep),
                        onZoomReset: _resetFontSize,
                        onOpenDataDir: () => unawaited(_openDataDir()),
                        onShowShortcuts: () =>
                            unawaited(showShortcutsDialog(context)),
                      ),
                      center: editorState.hasDocument
                          ? _DocumentStatusChip(
                              editorState: editorState,
                              onClose: editorState.isLoading
                                  ? null
                                  : _closeFile,
                            )
                          : null,
                    ),
                    Expanded(child: body),
                  ],
                ),
              )
            : Scaffold(
                appBar: _buildMobileAppBar(context, editorState),
                body: body,
              ),
      ),
    );
  }

  Widget _buildCanvas(EditorDocumentState editorState) {
    final busy = editorState.isLoading;
    final emptyState = EditorEmptyState(
      onOpenFile: busy ? null : _openFile,
      onCreateFile: busy ? null : _createFile,
      onOpenSettings: _openSettings,
      onOpenRecentFile: busy ? null : _openRecentFile,
    );
    return Column(
      children: [
        if (editorState.hasExternalConflict)
          _ExternalConflictBanner(
            onReload: _reloadFile,
            onOverwrite: _overwriteFile,
          ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: _webViewMounted
                    ? IndexedStack(
                        index: editorState.hasDocument ? 1 : 0,
                        children: [emptyState, const EditorWebView()],
                      )
                    : emptyState,
              ),
              if (editorState.isLoading)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
          ),
        ),
      ],
    );
  }

  PreferredSizeWidget _buildMobileAppBar(
    BuildContext context,
    EditorDocumentState editorState,
  ) {
    final tokens = context.meloaTokens;
    final busy = editorState.isLoading;
    return AppBar(
      titleSpacing: 16,
      title: editorState.hasDocument
          ? _DocumentStatusChip(
              editorState: editorState,
              onClose: busy ? null : _closeFile,
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MeloaBrandMark(size: 18),
                const SizedBox(width: 8),
                Text('Meloa', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: tokens.borderSubtle),
      ),
      actions: [
        IconButton(
          tooltip: '打开文档',
          icon: const Icon(LucideIcons.folderOpen, size: 18),
          onPressed: busy ? null : _openFile,
        ),
        IconButton(
          tooltip: '新建文档',
          icon: const Icon(LucideIcons.filePlus, size: 18),
          onPressed: busy ? null : _createFile,
        ),
        if (editorState.hasDocument)
          IconButton(
            tooltip: '保存',
            icon: const Icon(LucideIcons.save, size: 18),
            onPressed: (busy || editorState.isSaving) ? null : _saveFile,
          ),
        IconButton(
          tooltip: '设置',
          icon: const Icon(LucideIcons.settings, size: 18),
          onPressed: _openSettings,
        ),
      ],
    );
  }
}

class _DocumentStatusChip extends StatelessWidget {
  const _DocumentStatusChip({required this.editorState, required this.onClose});

  final EditorDocumentState editorState;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final statusLabel = editorState.isSaving
        ? '保存中...'
        : editorState.isDirty
        ? '未保存'
        : '已保存';

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.fileText, size: 14, color: tokens.textSecondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              editorState.fileName,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          if (editorState.isDirty) ...[
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: tokens.accent,
                shape: BoxShape.circle,
              ),
            ),
          ],
          const SizedBox(width: 8),
          Text(
            statusLabel,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: '关闭文档 (Ctrl+W)',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            padding: EdgeInsets.zero,
            icon: Icon(LucideIcons.x, size: 14, color: tokens.textSecondary),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _ExternalConflictBanner extends StatelessWidget {
  const _ExternalConflictBanner({
    required this.onReload,
    required this.onOverwrite,
  });

  final VoidCallback onReload;
  final VoidCallback onOverwrite;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.warning.withValues(alpha: 0.12),
        border: Border(bottom: BorderSide(color: tokens.borderSubtle)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.triangleAlert, size: 15, color: tokens.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '磁盘文件已被外部修改, 已暂停自动保存',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: onReload, child: const Text('重新加载')),
          const SizedBox(width: 6),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.warning,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: onOverwrite,
            child: const Text('覆盖保存'),
          ),
        ],
      ),
    );
  }
}
