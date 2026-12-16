import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/desktop_menu_bar.dart';
import 'package:meloa/app/widgets/desktop_title_bar.dart';
import 'package:meloa/app/widgets/editor_empty_state.dart';
import 'package:meloa/app/widgets/editor_status_bar.dart';
import 'package:meloa/app/widgets/left_sidebar_panel.dart';
import 'package:meloa/app/widgets/meloa_brand_mark.dart';
import 'package:meloa/app/widgets/resizable_side_panel.dart';
import 'package:meloa/app/widgets/right_sidebar_panel.dart';
import 'package:meloa/app/widgets/shortcuts_dialog.dart';
import 'package:meloa/app/widgets/sidebar_toggle_button.dart';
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

/// 浮岛分层主窗口宿主: 双可折叠拖拽侧栏, 圆角画布浮岛, 常驻复用唯一 WebView 与极简状态栏
class EditorHostPage extends ConsumerStatefulWidget {
  const EditorHostPage({super.key});

  @override
  ConsumerState<EditorHostPage> createState() => _EditorHostPageState();
}

class _EditorHostPageState extends ConsumerState<EditorHostPage> {
  static const double _fontSizeStep = 2.0;

  bool _webViewMounted = false;
  int _activeSidebarTransitions = 0;
  final ValueNotifier<bool> _freezeWebViewSize = ValueNotifier<bool>(false);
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
    _freezeWebViewSize.dispose();
    super.dispose();
  }

  void _handleSidebarTransitionChanged(bool active) {
    _activeSidebarTransitions = (_activeSidebarTransitions + (active ? 1 : -1))
        .clamp(0, 4);
    final shouldFreeze = _activeSidebarTransitions > 0;
    if (_freezeWebViewSize.value != shouldFreeze) {
      _freezeWebViewSize.value = shouldFreeze;
    }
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
      case EditorShortcutAction.toggleLeftSidebar:
        _toggleLeftSidebar();
      case EditorShortcutAction.toggleRightSidebar:
        _toggleRightSidebar();
    }
  }

  void _openFile() =>
      unawaited(EditorFileActions.pickAndOpenFile(context, ref));

  void _openRecentFile(String filePath) =>
      unawaited(EditorFileActions.openRecentFile(context, ref, filePath));

  void _createFile() =>
      unawaited(EditorFileActions.createAndOpenNewFile(context, ref));

  void _saveFile() =>
      unawaited(EditorFileActions.saveCurrentDocument(context, ref));

  void _reloadFromMenu() =>
      unawaited(EditorFileActions.reloadCurrentDocument(context, ref));

  void _reloadFile() =>
      unawaited(ref.read(editorControllerProvider.notifier).reloadFromDisk());

  void _overwriteFile() => unawaited(
    ref.read(editorControllerProvider.notifier).saveNow(forceOverwrite: true),
  );

  void _closeFile() =>
      unawaited(EditorFileActions.closeCurrentDocument(context, ref));

  void _openSettings([
    SettingsCategory category = SettingsCategory.appearance,
  ]) => unawaited(showMeloaSettings(context, initialCategory: category));

  void _execEditCommand(EditorEditCommand command) =>
      unawaited(ref.read(editorBridgeProvider).execCommand(command));

  void _adjustFontSize(double delta) => unawaited(
    ref
        .read(settingsControllerProvider.notifier)
        .update((s) => s.copyWith(fontSize: s.fontSize + delta)),
  );

  void _resetFontSize() => unawaited(
    ref
        .read(settingsControllerProvider.notifier)
        .update((s) => s.copyWith(fontSize: AppSettingsBounds.defaultFontSize)),
  );

  void _toggleLeftSidebar() => unawaited(
    ref
        .read(settingsControllerProvider.notifier)
        .update((s) => s.copyWith(sidebarVisible: !s.sidebarVisible)),
  );

  void _toggleRightSidebar() => unawaited(
    ref
        .read(settingsControllerProvider.notifier)
        .update((s) => s.copyWith(rightSidebarVisible: !s.rightSidebarVisible)),
  );

  void _resizeLeftSidebar(double width) => unawaited(
    ref
        .read(settingsControllerProvider.notifier)
        .update((s) => s.copyWith(sidebarWidth: width)),
  );

  void _resizeRightSidebar(double width) => unawaited(
    ref
        .read(settingsControllerProvider.notifier)
        .update((s) => s.copyWith(rightSidebarWidth: width)),
  );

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
    if (editorState.hasDocument || editorState.isLoading) {
      _webViewMounted = true;
    }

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
        const SingleActivator(
          LogicalKeyboardKey.backslash,
          control: true,
        ): () =>
            _dispatchShortcut(EditorShortcutAction.toggleLeftSidebar),
        const SingleActivator(
          LogicalKeyboardKey.backslash,
          control: true,
          shift: true,
        ): () =>
            _dispatchShortcut(EditorShortcutAction.toggleRightSidebar),
      },
      child: Focus(
        autofocus: true,
        child: Platform.isWindows
            ? _buildDesktopShell(context, editorState)
            : Scaffold(
                appBar: _buildMobileAppBar(context, editorState),
                body: _buildCanvas(editorState),
              ),
      ),
    );
  }

  Widget _buildDesktopShell(
    BuildContext context,
    EditorDocumentState editorState,
  ) {
    final tokens = context.meloaTokens;
    final settings = ref.watch(settingsControllerProvider);
    final busy = editorState.isLoading;

    return Scaffold(
      backgroundColor: tokens.chromeBackground,
      body: Column(
        children: [
          DesktopTitleBar(
            backgroundColor: tokens.chromeBackground,
            leadingAction: SidebarToggleButton(
              side: SidePanelSide.left,
              isOpen: settings.sidebarVisible,
              tooltip: settings.sidebarVisible
                  ? r'隐藏左侧栏 (Ctrl+\)'
                  : r'显示左侧栏 (Ctrl+\)',
              onPressed: _toggleLeftSidebar,
            ),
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
              onShowShortcuts: () => unawaited(showShortcutsDialog(context)),
              onToggleLeftSidebar: _toggleLeftSidebar,
              onToggleRightSidebar: _toggleRightSidebar,
            ),
            center: editorState.hasDocument
                ? _DocumentStatusChip(
                    editorState: editorState,
                    onClose: busy ? null : _closeFile,
                  )
                : null,
            trailing: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SidebarToggleButton(
                side: SidePanelSide.right,
                isOpen: settings.rightSidebarVisible,
                tooltip: settings.rightSidebarVisible
                    ? r'隐藏右侧栏 (Ctrl+Shift+\)'
                    : r'显示右侧栏 (Ctrl+Shift+\)',
                onPressed: _toggleRightSidebar,
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final openCount =
                    (settings.sidebarVisible ? 1 : 0) +
                    (settings.rightSidebarVisible ? 1 : 0);
                final effectiveMaxSide = openCount > 0
                    ? ((constraints.maxWidth - 300) / openCount).clamp(
                        160.0,
                        AppSettingsBounds.maxSidebarWidth,
                      )
                    : AppSettingsBounds.maxSidebarWidth;
                final effectiveMinSide =
                    effectiveMaxSide < AppSettingsBounds.minSidebarWidth
                    ? effectiveMaxSide
                    : AppSettingsBounds.minSidebarWidth;

                return Row(
                  children: [
                    ResizableSidePanel(
                      side: SidePanelSide.left,
                      visible: settings.sidebarVisible,
                      width: settings.sidebarWidth,
                      minWidth: effectiveMinSide,
                      maxWidth: effectiveMaxSide,
                      onResizeEnd: _resizeLeftSidebar,
                      onTransitionChanged: _handleSidebarTransitionChanged,
                      child: LeftSidebarPanel(
                        onCreateFile: busy ? null : _createFile,
                        onOpenFile: busy ? null : _openFile,
                        onOpenRecentFile: busy ? null : _openRecentFile,
                        onOpenSettings: _openSettings,
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 2, 6, 2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.canvasBackground,
                            borderRadius: MeloaRadius.canvasIsland,
                            border: Border.all(color: tokens.glassBorder),
                            boxShadow: tokens.shadowSubtle,
                          ),
                          child: ClipRRect(
                            borderRadius: MeloaRadius.canvasIsland,
                            child: _buildCanvas(editorState),
                          ),
                        ),
                      ),
                    ),
                    ResizableSidePanel(
                      side: SidePanelSide.right,
                      visible: settings.rightSidebarVisible,
                      width: settings.rightSidebarWidth,
                      minWidth: effectiveMinSide,
                      maxWidth: effectiveMaxSide,
                      onResizeEnd: _resizeRightSidebar,
                      onTransitionChanged: _handleSidebarTransitionChanged,
                      child: RightSidebarPanel(
                        onOpenSettings: _openSettings,
                        onZoomIn: () => _adjustFontSize(_fontSizeStep),
                        onZoomOut: () => _adjustFontSize(-_fontSizeStep),
                        onZoomReset: _resetFontSize,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          EditorStatusBar(
            onZoomReset: _resetFontSize,
            onOpenSettings: _openSettings,
            onShowShortcuts: () => unawaited(showShortcutsDialog(context)),
          ),
        ],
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
                        children: [
                          emptyState,
                          FrozenSizeGuard(
                            freezeListenable: _freezeWebViewSize,
                            child: const EditorWebView(),
                          ),
                        ],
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

    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.fromLTRB(10, 2, 4, 2),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated.withValues(alpha: 0.72),
        borderRadius: MeloaRadius.control,
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.fileText, size: 13, color: tokens.textSecondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              editorState.fileName,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
          if (editorState.isDirty || editorState.isSaving) ...[
            const SizedBox(width: 6),
            AnimatedContainer(
              duration: MeloaMotion.fast,
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: editorState.isSaving ? tokens.warning : tokens.accent,
                shape: BoxShape.circle,
              ),
            ),
          ],
          const SizedBox(width: 4),
          IconButton(
            tooltip: '关闭文档 (Ctrl+W)',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
            padding: EdgeInsets.zero,
            icon: Icon(LucideIcons.x, size: 12.5, color: tokens.textMuted),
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
