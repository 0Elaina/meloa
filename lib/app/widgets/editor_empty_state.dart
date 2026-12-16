import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/meloa_brand_mark.dart';
import 'package:meloa/features/workspace/data/recent_files_repository.dart';
import 'package:path/path.dart' as p;

/// 无打开文档时的分层氛围起始页: 柔和氛围光底层, 毛玻璃快捷卡片与最近文档列表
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
    final recentList = recentAsync.asData?.value ?? const <RecentFileEntry>[];

    return Stack(
      children: [
        Positioned.fill(child: _AmbientBackdrop(tokens: tokens)),
        Positioned.fill(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tokens.surfaceGlass,
                                borderRadius: MeloaRadius.card,
                                border: Border.all(color: tokens.glassBorder),
                                boxShadow: tokens.shadowSubtle,
                              ),
                              child: const MeloaBrandMark(size: 26),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              'Meloa',
                              style: textTheme.headlineSmall?.copyWith(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        )
                        .animate()
                        .fadeIn(
                          duration: MeloaMotion.normal,
                          curve: MeloaMotion.spring,
                        )
                        .slideY(
                          begin: 0.08,
                          end: 0,
                          duration: MeloaMotion.normal,
                          curve: MeloaMotion.spring,
                        ),
                    const SizedBox(height: 28),
                    LayoutBuilder(
                          builder: (context, constraints) {
                            final cards = [
                              _QuickActionCard(
                                icon: LucideIcons.filePlus,
                                label: '新建文档',
                                shortcut: Platform.isWindows ? 'Ctrl+N' : null,
                                onTap: onCreateFile,
                              ),
                              _QuickActionCard(
                                icon: LucideIcons.folderOpen,
                                label: '打开文档',
                                shortcut: Platform.isWindows ? 'Ctrl+O' : null,
                                onTap: onOpenFile,
                              ),
                              if (onOpenSettings != null)
                                _QuickActionCard(
                                  icon: LucideIcons.settings,
                                  label: '设置',
                                  shortcut: Platform.isWindows
                                      ? 'Ctrl+,'
                                      : null,
                                  onTap: onOpenSettings,
                                ),
                            ];

                            if (constraints.maxWidth < 460) {
                              return Column(
                                children: [
                                  for (var i = 0; i < cards.length; i++) ...[
                                    if (i > 0) const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: cards[i],
                                    ),
                                  ],
                                ],
                              );
                            }

                            return Row(
                              children: [
                                for (var i = 0; i < cards.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 12),
                                  Expanded(child: cards[i]),
                                ],
                              ],
                            );
                          },
                        )
                        .animate(delay: const Duration(milliseconds: 55))
                        .fadeIn(
                          duration: MeloaMotion.normal,
                          curve: MeloaMotion.spring,
                        )
                        .slideY(
                          begin: 0.06,
                          end: 0,
                          duration: MeloaMotion.normal,
                          curve: MeloaMotion.spring,
                        ),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        Text(
                          '最近打开',
                          style: textTheme.labelMedium?.copyWith(
                            color: tokens.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        if (recentList.isNotEmpty)
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              minimumSize: const Size(0, 26),
                              foregroundColor: tokens.textMuted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            onPressed: () => unawaited(
                              ref
                                  .read(recentFilesRepositoryProvider)
                                  .clearAll(),
                            ),
                            child: const Text('清空'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _RecentFilesGlassCard(
                          items: recentList,
                          onOpenRecentFile: onOpenRecentFile,
                          onRemove: (path) => unawaited(
                            ref
                                .read(recentFilesRepositoryProvider)
                                .removeByPath(path),
                          ),
                        )
                        .animate(delay: const Duration(milliseconds: 110))
                        .fadeIn(
                          duration: MeloaMotion.normal,
                          curve: MeloaMotion.spring,
                        )
                        .slideY(
                          begin: 0.05,
                          end: 0,
                          duration: MeloaMotion.normal,
                          curve: MeloaMotion.spring,
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AmbientBackdrop extends StatelessWidget {
  const _AmbientBackdrop({required this.tokens});

  final MeloaThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.canvasBackground,
        gradient: RadialGradient(
          center: const Alignment(-0.55, -0.75),
          radius: 1.15,
          colors: [
            tokens.accent.withValues(alpha: isDark ? 0.11 : 0.065),
            tokens.canvasBackground.withValues(alpha: 0),
          ],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.75, 0.85),
            radius: 1.05,
            colors: [
              tokens.secondaryAccent.withValues(alpha: isDark ? 0.08 : 0.045),
              tokens.canvasBackground.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatefulWidget {
  const _QuickActionCard({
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
  State<_QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<_QuickActionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final enabled = widget.onTap != null;
    final activeHover = _hovered && enabled;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: MeloaMotion.fast,
          curve: MeloaMotion.spring,
          transform: Matrix4.translationValues(0, activeHover ? -2 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: MeloaRadius.card,
            boxShadow: activeHover ? tokens.shadowSubtle : const [],
          ),
          child: ClipRRect(
            borderRadius: MeloaRadius.card,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: AnimatedContainer(
                duration: MeloaMotion.fast,
                curve: MeloaMotion.easeOut,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: activeHover
                      ? tokens.surfaceElevated.withValues(alpha: 0.92)
                      : tokens.surfaceGlass,
                  borderRadius: MeloaRadius.card,
                  border: Border.all(
                    color: activeHover
                        ? tokens.accent.withValues(alpha: 0.5)
                        : tokens.glassBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedContainer(
                          duration: MeloaMotion.fast,
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: activeHover
                                ? tokens.accentSoft
                                : tokens.sidebarBackground,
                            borderRadius: MeloaRadius.control,
                          ),
                          child: Icon(
                            widget.icon,
                            size: 15,
                            color: activeHover
                                ? tokens.accent
                                : tokens.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        if (widget.shortcut != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.sidebarBackground,
                              borderRadius: MeloaRadius.chip,
                              border: Border.all(color: tokens.borderSubtle),
                            ),
                            child: Text(
                              widget.shortcut!,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: tokens.textMuted),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: enabled ? tokens.textPrimary : tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentFilesGlassCard extends StatelessWidget {
  const _RecentFilesGlassCard({
    required this.items,
    required this.onOpenRecentFile,
    required this.onRemove,
  });

  final List<RecentFileEntry> items;
  final ValueChanged<String>? onOpenRecentFile;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;

    return ClipRRect(
      borderRadius: MeloaRadius.card,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surfaceGlass,
            borderRadius: MeloaRadius.card,
            border: Border.all(color: tokens.glassBorder),
          ),
          child: items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 22,
                  ),
                  child: Center(
                    child: Text(
                      '暂无最近打开的文档',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    children: [
                      for (final item in items)
                        _RecentFileRow(
                          item: item,
                          onOpen: onOpenRecentFile == null
                              ? null
                              : () => onOpenRecentFile!(item.filePath),
                          onRemove: () => onRemove(item.filePath),
                        ),
                    ],
                  ),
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

  final RecentFileEntry item;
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered ? tokens.surfaceHover : Colors.transparent,
            borderRadius: MeloaRadius.control,
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.fileText,
                size: 15,
                color: _hovered ? tokens.accent : tokens.textSecondary,
              ),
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
