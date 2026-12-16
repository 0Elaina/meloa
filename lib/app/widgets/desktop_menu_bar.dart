import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/editor/domain/editor_constants.dart';
import 'package:meloa/features/editor/presentation/editor_controller.dart';
import 'package:meloa/features/settings/presentation/settings_shell.dart';
import 'package:meloa/features/workspace/data/recent_files_repository.dart';
import 'package:path/path.dart' as p;

/// 桌面端顶部原生 MenuBar (文件 / 编辑 / 视图 / 帮助), 依托 AppTheme 全局桌面菜单样式
class DesktopMenuBar extends ConsumerWidget {
  const DesktopMenuBar({
    super.key,
    required this.onNewFile,
    required this.onOpenFile,
    required this.onOpenRecentFile,
    required this.onSaveFile,
    required this.onReloadFile,
    required this.onCloseFile,
    required this.onOpenSettings,
    required this.onExitApp,
    required this.onEditCommand,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onZoomReset,
    required this.onOpenDataDir,
    required this.onShowShortcuts,
    this.onToggleLeftSidebar,
    this.onToggleRightSidebar,
  });

  final VoidCallback onNewFile;
  final VoidCallback onOpenFile;
  final ValueChanged<String> onOpenRecentFile;
  final VoidCallback onSaveFile;
  final VoidCallback onReloadFile;
  final VoidCallback onCloseFile;
  final ValueChanged<SettingsCategory> onOpenSettings;
  final VoidCallback onExitApp;
  final ValueChanged<EditorEditCommand> onEditCommand;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomReset;
  final VoidCallback onOpenDataDir;
  final VoidCallback onShowShortcuts;
  final VoidCallback? onToggleLeftSidebar;
  final VoidCallback? onToggleRightSidebar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.meloaTokens;
    final editorState = ref.watch(editorControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final recentFiles =
        ref.watch(recentFilesProvider).asData?.value ??
        const <RecentFileEntry>[];

    final busy = editorState.isLoading;
    final hasDoc = editorState.hasDocument;
    final canEdit = hasDoc && !busy;
    final titleCounts = <String, int>{};
    for (final file in recentFiles) {
      titleCounts[file.title] = (titleCounts[file.title] ?? 0) + 1;
    }

    final topButtonStyle = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 9),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 26)),
      maximumSize: const WidgetStatePropertyAll(Size(double.infinity, 26)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: MeloaRadius.chip),
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return tokens.surfaceHover;
        }
        return Colors.transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return tokens.textPrimary;
        }
        return tokens.textSecondary;
      }),
      textStyle: WidgetStatePropertyAll(
        Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

    return MenuBar(
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(Colors.transparent),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
        shadowColor: WidgetStatePropertyAll(Colors.transparent),
        elevation: WidgetStatePropertyAll(0),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
      ),
      children: [
        SubmenuButton(
          style: topButtonStyle,
          menuChildren: [
            _item(
              context,
              icon: LucideIcons.filePlus,
              label: '新建文档',
              shortcut: 'Ctrl+N',
              onPressed: busy ? null : onNewFile,
            ),
            _item(
              context,
              icon: LucideIcons.folderOpen,
              label: '打开文档',
              shortcut: 'Ctrl+O',
              onPressed: busy ? null : onOpenFile,
            ),
            SubmenuButton(
              leadingIcon: const Icon(LucideIcons.clock, size: 14),
              menuChildren: [
                if (recentFiles.isEmpty)
                  const MenuItemButton(onPressed: null, child: Text('暂无最近文档'))
                else ...[
                  for (final file in recentFiles)
                    MenuItemButton(
                      leadingIcon: const Icon(LucideIcons.fileText, size: 14),
                      onPressed: busy
                          ? null
                          : () => onOpenRecentFile(file.filePath),
                      child: Tooltip(
                        message: file.filePath,
                        waitDuration: const Duration(milliseconds: 400),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 260),
                          child: Text(
                            _formatRecentLabel(
                              file,
                              duplicateTitle:
                                  (titleCounts[file.title] ?? 0) > 1,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  _divider(),
                  MenuItemButton(
                    leadingIcon: const Icon(LucideIcons.trash2, size: 14),
                    onPressed: () => unawaited(
                      ref.read(recentFilesRepositoryProvider).clearAll(),
                    ),
                    child: const Text('清空最近记录'),
                  ),
                ],
              ],
              child: const Text('最近打开'),
            ),
            _divider(),
            _item(
              context,
              icon: LucideIcons.save,
              label: '保存',
              shortcut: 'Ctrl+S',
              onPressed: (canEdit && !editorState.isSaving) ? onSaveFile : null,
            ),
            _item(
              context,
              icon: LucideIcons.refreshCw,
              label: '重新加载',
              onPressed: (canEdit && !editorState.isSaving)
                  ? onReloadFile
                  : null,
            ),
            _item(
              context,
              icon: LucideIcons.x,
              label: '关闭文档',
              shortcut: 'Ctrl+W',
              onPressed: canEdit ? onCloseFile : null,
            ),
            _divider(),
            _item(
              context,
              icon: LucideIcons.settings,
              label: '设置',
              shortcut: 'Ctrl+,',
              onPressed: () => onOpenSettings(SettingsCategory.appearance),
            ),
            _item(
              context,
              icon: LucideIcons.logOut,
              label: '退出',
              shortcut: 'Alt+F4',
              onPressed: onExitApp,
            ),
          ],
          child: const Text('文件'),
        ),
        SubmenuButton(
          style: topButtonStyle,
          menuChildren: [
            _item(
              context,
              icon: LucideIcons.undo2,
              label: '撤销',
              shortcut: 'Ctrl+Z',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.undo)
                  : null,
            ),
            _item(
              context,
              icon: LucideIcons.redo2,
              label: '重做',
              shortcut: 'Ctrl+Y',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.redo)
                  : null,
            ),
            _divider(),
            _item(
              context,
              icon: LucideIcons.scissors,
              label: '剪切',
              shortcut: 'Ctrl+X',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.cut)
                  : null,
            ),
            _item(
              context,
              icon: LucideIcons.copy,
              label: '复制',
              shortcut: 'Ctrl+C',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.copy)
                  : null,
            ),
            _item(
              context,
              icon: LucideIcons.squareCheck,
              label: '全选',
              shortcut: 'Ctrl+A',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.selectAll)
                  : null,
            ),
          ],
          child: const Text('编辑'),
        ),
        SubmenuButton(
          style: topButtonStyle,
          menuChildren: [
            if (onToggleLeftSidebar != null)
              _item(
                context,
                icon: LucideIcons.panelLeft,
                label: settings.sidebarVisible ? '隐藏左侧栏' : '显示左侧栏',
                shortcut: r'Ctrl+\',
                onPressed: onToggleLeftSidebar,
              ),
            if (onToggleRightSidebar != null)
              _item(
                context,
                icon: LucideIcons.panelRight,
                label: settings.rightSidebarVisible ? '隐藏右侧栏' : '显示右侧栏',
                shortcut: r'Ctrl+Shift+\',
                onPressed: onToggleRightSidebar,
              ),
            if (onToggleLeftSidebar != null || onToggleRightSidebar != null)
              _divider(),
            _themeModeItem(
              context,
              ref,
              label: '跟随系统',
              mode: AppThemePreference.system,
              current: settings.themeMode,
            ),
            _themeModeItem(
              context,
              ref,
              label: '浅色模式',
              mode: AppThemePreference.light,
              current: settings.themeMode,
            ),
            _themeModeItem(
              context,
              ref,
              label: '深色模式',
              mode: AppThemePreference.dark,
              current: settings.themeMode,
            ),
            _divider(),
            _item(
              context,
              icon: LucideIcons.zoomIn,
              label: '放大字号',
              shortcut: 'Ctrl+=',
              onPressed: onZoomIn,
            ),
            _item(
              context,
              icon: LucideIcons.zoomOut,
              label: '缩小字号',
              shortcut: 'Ctrl+-',
              onPressed: onZoomOut,
            ),
            _item(
              context,
              icon: LucideIcons.rotateCcw,
              label: '重置字号',
              shortcut: 'Ctrl+0',
              onPressed: onZoomReset,
            ),
            _divider(),
            _item(
              context,
              icon: LucideIcons.palette,
              label: '外观设置',
              onPressed: () => onOpenSettings(SettingsCategory.appearance),
            ),
          ],
          child: const Text('视图'),
        ),
        SubmenuButton(
          style: topButtonStyle,
          menuChildren: [
            _item(
              context,
              icon: LucideIcons.folder,
              label: '打开数据目录',
              onPressed: onOpenDataDir,
            ),
            _item(
              context,
              icon: LucideIcons.keyboard,
              label: '快捷键一览',
              onPressed: onShowShortcuts,
            ),
            _divider(),
            _item(
              context,
              icon: LucideIcons.info,
              label: '关于 Meloa',
              onPressed: () => onOpenSettings(SettingsCategory.data),
            ),
          ],
          child: const Text('帮助'),
        ),
      ],
    );
  }

  static Widget _divider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Divider(height: 1),
    );
  }

  static String _formatRecentLabel(
    RecentFileEntry file, {
    required bool duplicateTitle,
  }) {
    if (!duplicateTitle) {
      return file.title;
    }
    final parentDir = p.dirname(file.filePath);
    final parentName = p.basename(parentDir);
    final suffix = parentName.isEmpty ? parentDir : parentName;
    return '${file.title} - $suffix';
  }

  MenuItemButton _item(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? shortcut,
    VoidCallback? onPressed,
  }) {
    final tokens = context.meloaTokens;
    return MenuItemButton(
      leadingIcon: Icon(icon, size: 14),
      onPressed: onPressed,
      trailingIcon: shortcut == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 20),
              child: Text(
                shortcut,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tokens.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
      child: Text(label),
    );
  }

  MenuItemButton _themeModeItem(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required AppThemePreference mode,
    required AppThemePreference current,
  }) {
    final tokens = context.meloaTokens;
    return MenuItemButton(
      leadingIcon: current == mode
          ? Icon(LucideIcons.check, size: 14, color: tokens.accent)
          : const SizedBox(width: 14),
      onPressed: () => unawaited(
        ref
            .read(settingsControllerProvider.notifier)
            .update((s) => s.copyWith(themeMode: mode)),
      ),
      child: Text(label),
    );
  }
}
