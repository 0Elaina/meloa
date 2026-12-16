import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/meloa_brand_mark.dart';
import 'package:meloa/core/db/app_database.dart';
import 'package:meloa/features/workspace/data/recent_files_repository.dart';
import 'package:path/path.dart' as p;

/// 无打开文档时的无边框起始页 (VS Code / Zed 风格: 快捷操作 + 最近打开列表)
class EditorEmptyState extends ConsumerWidget {
  const EditorEmptyState({
    super.key,
    required this.onOpenFile,
    required this.onCreateFile,
    this.onOpenSettings,
    this.onOpenRecentFile,
  });

  final VoidCallback? onOpenFile;
  final VoidCallback? onCreateFile;
  final VoidCallback? onOpenSettings;
  final ValueChanged<String>? onOpenRecentFile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.meloaTokens;
    final textTheme = Theme.of(context).textTheme;
    final recentAsync = ref.watch(recentFilesProvider);
    final recentList = recentAsync.asData?.value ?? const <RecentFile>[];

    return ColoredBox(
      color: tokens.canvasBackground,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                      children: [
                        const MeloaBrandMark(size: 34),
                        const SizedBox(width: 12),
                        Text(
                          'Meloa',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    )
                    .animate()
                    .fadeIn(
                      duration: MeloaMotion.normal,
                      curve: MeloaMotion.emphasized,
                    )
                    .slideY(
                      begin: 0.08,
                      end: 0,
                      duration: MeloaMotion.normal,
                      curve: MeloaMotion.emphasized,
                    ),
                const SizedBox(height: 32),
                _SectionHeader(title: '开始'),
                const SizedBox(height: 8),
                Column(
                      children: [
                        _StartActionRow(
                          icon: LucideIcons.filePlus,
                          label: '新建文档',
                          shortcut: Platform.isWindows ? 'Ctrl+N' : null,
                          onTap: onCreateFile,
                        ),
                        _StartActionRow(
                          icon: LucideIcons.folderOpen,
                          label: '打开文档',
                          shortcut: Platform.isWindows ? 'Ctrl+O' : null,
                          onTap: onOpenFile,
                        ),
                        if (onOpenSettings != null)
                          _StartActionRow(
                            icon: LucideIcons.settings,
                            label: '设置',
                            shortcut: Platform.isWindows ? 'Ctrl+,' : null,
                            onTap: onOpenSettings,
                          ),
                      ],
                    )
                    .animate(delay: const Duration(milliseconds: 50))
                    .fadeIn(
                      duration: MeloaMotion.normal,
                      curve: MeloaMotion.emphasized,
                    )
                    .slideY(
                      begin: 0.06,
                      end: 0,
                      duration: MeloaMotion.normal,
                      curve: MeloaMotion.emphasized,
                    ),
                const SizedBox(height: 28),
                _SectionHeader(
                  title: '最近打开',
                  trailing: recentList.isEmpty
                      ? null
                      : TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: tokens.textMuted,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () => unawaited(
                            ref.read(recentFilesRepositoryProvider).clearAll(),
                          ),
                          child: const Text('清空'),
                        ),
                ),
                const SizedBox(height: 8),
                _buildRecentList(context, ref, recentList)
                    .animate(delay: const Duration(milliseconds: 100))
                    .fadeIn(
                      duration: MeloaMotion.normal,
                      curve: MeloaMotion.emphasized,
                    )
                    .slideY(
                      begin: 0.05,
                      end: 0,
                      duration: MeloaMotion.normal,
                      curve: MeloaMotion.emphasized,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentList(
    BuildContext context,
    WidgetRef ref,
    List<RecentFile> items,
  ) {
    final tokens = context.meloaTokens;
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Text(
          '暂无最近打开的文档',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
        ),
      );
    }

    return Column(
      children: [
        for (final item in items)
          _RecentFileRow(
            item: item,
            onOpen: onOpenRecentFile == null
                ? null
                : () => onOpenRecentFile!(item.filePath),
            onRemove: () => unawaited(
              ref
                  .read(recentFilesRepositoryProvider)
                  .removeByPath(item.filePath),
            ),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: tokens.textMuted),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

class _StartActionRow extends StatefulWidget {
  const _StartActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.shortcut,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? shortcut;

  @override
  State<_StartActionRow> createState() => _StartActionRowState();
}

class _StartActionRowState extends State<_StartActionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final enabled = widget.onTap != null;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: MeloaMotion.fast,
          curve: MeloaMotion.easeOut,
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: (_hovered && enabled)
                ? tokens.surfaceHover
                : Colors.transparent,
            borderRadius: MeloaRadius.control,
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 16,
                color: (_hovered && enabled)
                    ? tokens.accent
                    : tokens.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: enabled ? tokens.textPrimary : tokens.textMuted,
                  ),
                ),
              ),
              if (widget.shortcut != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.sidebarBackground,
                    borderRadius: MeloaRadius.chip,
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Text(
                    widget.shortcut!,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentFileRow extends StatefulWidget {
  const _RecentFileRow({
    required this.item,
    required this.onOpen,
    required this.onRemove,
  });

  final RecentFile item;
  final VoidCallback? onOpen;
  final VoidCallback onRemove;

  @override
  State<_RecentFileRow> createState() => _RecentFileRowState();
}

class _RecentFileRowState extends State<_RecentFileRow> {
  bool _hovered = false;

  String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) {
      return '刚刚';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes} 分钟前';
    }
    if (diff.inDays < 1) {
      return '${diff.inHours} 小时前';
    }
    if (diff.inDays == 1) {
      return '昨天';
    }
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    return '$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final parentDir = p.dirname(widget.item.filePath);

    return MouseRegion(
      cursor: widget.onOpen != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onOpen,
        child: AnimatedContainer(
          duration: MeloaMotion.fast,
          curve: MeloaMotion.easeOut,
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered ? tokens.surfaceHover : Colors.transparent,
            borderRadius: MeloaRadius.control,
          ),
          child: Row(
            children: [
              Icon(LucideIcons.fileText, size: 15, color: tokens.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.title,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      parentDir,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (_hovered)
                IconButton(
                  tooltip: '从最近列表移除',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(LucideIcons.x, size: 13, color: tokens.textMuted),
                  onPressed: widget.onRemove,
                )
              else
                Text(
                  _formatRelativeTime(widget.item.lastOpenedAt),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
