import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/features/editor/presentation/editor_controller.dart';
import 'package:meloa/features/workspace/data/recent_files_repository.dart';
import 'package:path/path.dart' as p;

/// 左侧栏内容面板: 最近文档列表, 新建/打开快捷操作与底部固定设置入口
class LeftSidebarPanel extends ConsumerWidget {
  const LeftSidebarPanel({
    super.key,
    required this.onCreateFile,
    required this.onOpenFile,
    required this.onOpenRecentFile,
    required this.onOpenSettings,
  });

  final VoidCallback? onCreateFile;
  final VoidCallback? onOpenFile;
  final ValueChanged<String>? onOpenRecentFile;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.meloaTokens;
    final activePath = ref.watch(
      editorControllerProvider.select((s) => s.filePath),
    );
    final recentFiles =
        ref.watch(recentFilesProvider).asData?.value ??
        const <RecentFileEntry>[];

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 2, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 2, 6),
            child: Row(
              children: [
                Text(
                  '最近文档',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: tokens.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                _PanelHeaderAction(
                  tooltip: '新建文档 (Ctrl+N)',
                  icon: LucideIcons.filePlus,
                  onPressed: onCreateFile,
                ),
                _PanelHeaderAction(
                  tooltip: '打开文档 (Ctrl+O)',
                  icon: LucideIcons.folderOpen,
                  onPressed: onOpenFile,
                ),
              ],
            ),
          ),
          Expanded(
            child: recentFiles.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '暂无最近打开的文档',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    itemCount: recentFiles.length,
                    itemBuilder: (context, index) {
                      final item = recentFiles[index];
                      return _SidebarRecentItem(
                        item: item,
                        selected:
                            activePath != null &&
                            p.equals(activePath, item.filePath),
                        onTap: onOpenRecentFile == null
                            ? null
                            : () => onOpenRecentFile!(item.filePath),
                        onRemove: () => unawaited(
                          ref
                              .read(recentFilesRepositoryProvider)
                              .removeByPath(item.filePath),
                        ),
                      );
                    },
                  ),
          ),
          Divider(height: 1, color: tokens.borderSubtle),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _SidebarSettingsButton(onTap: onOpenSettings),
          ),
        ],
      ),
    );
  }
}

class _SidebarSettingsButton extends StatefulWidget {
  const _SidebarSettingsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_SidebarSettingsButton> createState() => _SidebarSettingsButtonState();
}

class _SidebarSettingsButtonState extends State<_SidebarSettingsButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Tooltip(
      message: '设置 (Ctrl+,)',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: MeloaMotion.fast,
            curve: MeloaMotion.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: _hovered ? tokens.surfaceHover : Colors.transparent,
              borderRadius: MeloaRadius.control,
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.settings,
                  size: 14.5,
                  color: _hovered ? tokens.textPrimary : tokens.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '设置',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _hovered
                          ? tokens.textPrimary
                          : tokens.textSecondary,
                    ),
                  ),
                ),
                Text(
                  'Ctrl+,',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelHeaderAction extends StatelessWidget {
  const _PanelHeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
      padding: EdgeInsets.zero,
      icon: Icon(icon, size: 14),
      onPressed: onPressed,
    );
  }
}

class _SidebarRecentItem extends StatefulWidget {
  const _SidebarRecentItem({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onRemove,
  });

  final RecentFileEntry item;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback onRemove;

  @override
  State<_SidebarRecentItem> createState() => _SidebarRecentItemState();
}

class _SidebarRecentItemState extends State<_SidebarRecentItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final parentName = p.basename(p.dirname(widget.item.filePath));

    return Tooltip(
      message: widget.item.filePath,
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: MeloaMotion.fast,
            curve: MeloaMotion.easeOut,
            margin: const EdgeInsets.only(bottom: 2),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: widget.selected
                  ? tokens.accentSoft
                  : _hovered
                  ? tokens.surfaceHover
                  : Colors.transparent,
              borderRadius: MeloaRadius.control,
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.fileText,
                  size: 14,
                  color: widget.selected ? tokens.accent : tokens.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.title,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: widget.selected
                              ? tokens.accent
                              : tokens.textPrimary,
                          fontWeight: widget.selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (parentName.isNotEmpty)
                        Text(
                          parentName,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: tokens.textMuted),
                        ),
                    ],
                  ),
                ),
                if (_hovered)
                  IconButton(
                    tooltip: '移除记录',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 22,
                      minHeight: 22,
                    ),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      LucideIcons.x,
                      size: 12,
                      color: tokens.textMuted,
                    ),
                    onPressed: widget.onRemove,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
