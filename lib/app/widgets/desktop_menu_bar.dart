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

/// 桌面端顶部原生 MenuBar (文件 / 编辑 / 视图 / 帮助), 基于 Material 3 MenuBar 构建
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
        EdgeInsets.symmetric(horizontal: 10),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 28)),
      maximumSize: const WidgetStatePropertyAll(Size(double.infinity, 28)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: MeloaRadius.chip),
      ),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return tokens.textPrimary;
        }
        return tokens.textSecondary;
      }),
      overlayColor: WidgetStatePropertyAll(tokens.surfaceHover),
      textStyle: WidgetStatePropertyAll(
        Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12.5),
      ),
    );

    final menuStyle = MenuStyle(
      backgroundColor: WidgetStatePropertyAll(tokens.surfaceElevated),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(6),
      shadowColor: WidgetStatePropertyAll(
        tokens.shadowColor.withValues(alpha: 0.2),
      ),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: MeloaRadius.control,
          side: BorderSide(color: tokens.borderSubtle),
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
          menuStyle: menuStyle,
          menuChildren: [
            _item(
              context,
              label: '新建文档',
              shortcut: 'Ctrl+N',
              onPressed: busy ? null : onNewFile,
            ),
            _item(
              context,
              label: '打开文档',
              shortcut: 'Ctrl+O',
              onPressed: busy ? null : onOpenFile,
            ),
            SubmenuButton(
              menuStyle: menuStyle,
              menuChildren: [
                if (recentFiles.isEmpty)
                  const MenuItemButton(onPressed: null, child: Text('暂无最近文档'))
                else ...[
                  for (final file in recentFiles)
                    MenuItemButton(
                      onPressed: busy
                          ? null
                          : () => onOpenRecentFile(file.filePath),
                      child: Tooltip(
                        message: file.filePath,
                        waitDuration: const Duration(milliseconds: 400),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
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
                  const Divider(height: 8),
                  MenuItemButton(
                    onPressed: () => unawaited(
                      ref.read(recentFilesRepositoryProvider).clearAll(),
                    ),
                    child: const Text('清空最近记录'),
                  ),
                ],
              ],
              child: const Text('最近打开'),
            ),
            const Divider(height: 8),
            _item(
              context,
              label: '保存',
              shortcut: 'Ctrl+S',
              onPressed: (canEdit && !editorState.isSaving) ? onSaveFile : null,
            ),
            _item(
              context,
              label: '重新加载',
              onPressed: (canEdit && !editorState.isSaving)
                  ? onReloadFile
                  : null,
            ),
            _item(
              context,
              label: '关闭文档',
              shortcut: 'Ctrl+W',
              onPressed: canEdit ? onCloseFile : null,
            ),
            const Divider(height: 8),
            _item(
              context,
              label: '设置',
              shortcut: 'Ctrl+,',
              onPressed: () => onOpenSettings(SettingsCategory.appearance),
            ),
            _item(
              context,
              label: '退出',
              shortcut: 'Alt+F4',
              onPressed: onExitApp,
            ),
          ],
          child: const Text('文件'),
        ),
        SubmenuButton(
          style: topButtonStyle,
          menuStyle: menuStyle,
          menuChildren: [
            _item(
              context,
              label: '撤销',
              shortcut: 'Ctrl+Z',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.undo)
                  : null,
            ),
            _item(
              context,
              label: '重做',
              shortcut: 'Ctrl+Y',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.redo)
                  : null,
            ),
            const Divider(height: 8),
            _item(
              context,
              label: '剪切',
              shortcut: 'Ctrl+X',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.cut)
                  : null,
            ),
            _item(
              context,
              label: '复制',
              shortcut: 'Ctrl+C',
              onPressed: canEdit
                  ? () => onEditCommand(EditorEditCommand.copy)
                  : null,
            ),
            _item(
              context,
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
          menuStyle: menuStyle,
          menuChildren: [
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
            const Divider(height: 8),
            _item(
              context,
              label: '放大字号',
              shortcut: 'Ctrl+=',
              onPressed: onZoomIn,
            ),
            _item(
              context,
              label: '缩小字号',
              shortcut: 'Ctrl+-',
              onPressed: onZoomOut,
            ),
            _item(
              context,
              label: '重置字号',
              shortcut: 'Ctrl+0',
              onPressed: onZoomReset,
            ),
            const Divider(height: 8),
            _item(
              context,
              label: '外观设置',
              onPressed: () => onOpenSettings(SettingsCategory.appearance),
            ),
          ],
          child: const Text('视图'),
        ),
        SubmenuButton(
          style: topButtonStyle,
          menuStyle: menuStyle,
          menuChildren: [
            _item(context, label: '打开数据目录', onPressed: onOpenDataDir),
            _item(context, label: '快捷键一览', onPressed: onShowShortcuts),
            const Divider(height: 8),
            _item(
              context,
              label: '关于 Meloa',
              onPressed: () => onOpenSettings(SettingsCategory.data),
            ),
          ],
          child: const Text('帮助'),
        ),
      ],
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
    required String label,
    String? shortcut,
    VoidCallback? onPressed,
  }) {
    final tokens = context.meloaTokens;
    return MenuItemButton(
      onPressed: onPressed,
      trailingIcon: shortcut == null
          ? null
          : Text(
              shortcut,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
            ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 120),
        child: Text(label),
      ),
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
