import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/glass_dialog_frame.dart';

/// 展示当前已生效快捷键的毛玻璃总览弹窗
Future<void> showShortcutsDialog(BuildContext context) {
  return showMeloaGlassDialog<void>(
    context,
    barrierLabel: '关闭快捷键一览',
    maxWidth: 420,
    builder: (_) => const _ShortcutsDialogContent(),
  );
}

class _ShortcutsDialogContent extends StatelessWidget {
  const _ShortcutsDialogContent();

  static const List<(String, List<(String, String)>)> _groups = [
    (
      '文件与窗口',
      [
        ('新建文档', 'Ctrl+N'),
        ('打开文档', 'Ctrl+O'),
        ('保存文档', 'Ctrl+S'),
        ('关闭文档', 'Ctrl+W'),
        ('打开设置', 'Ctrl+,'),
      ],
    ),
    (
      '布局与视图',
      [
        ('切换左侧栏', r'Ctrl+\'),
        ('切换右侧栏', r'Ctrl+Shift+\'),
        ('放大字号', 'Ctrl+='),
        ('缩小字号', 'Ctrl+-'),
        ('重置字号', 'Ctrl+0'),
      ],
    ),
    ('编辑', [('撤销', 'Ctrl+Z'), ('重做', 'Ctrl+Y')]),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 10, 12),
          child: Row(
            children: [
              Text('快捷键', style: textTheme.titleMedium),
              const Spacer(),
              IconButton(
                tooltip: '关闭 (Esc)',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  LucideIcons.x,
                  size: 16,
                  color: tokens.textSecondary,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: tokens.borderSubtle),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < _groups.length; i++) ...[
                  if (i > 0) const SizedBox(height: 16),
                  Text(
                    _groups[i].$1,
                    style: textTheme.labelMedium?.copyWith(
                      color: tokens.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final (label, keys) in _groups[i].$2)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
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
                              keys,
                              style: textTheme.labelSmall?.copyWith(
                                color: tokens.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
