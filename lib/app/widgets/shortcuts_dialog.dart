import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';

/// 展示当前已生效快捷键的简洁总览弹窗
Future<void> showShortcutsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => const _ShortcutsDialog(),
  );
}

class _ShortcutsDialog extends StatelessWidget {
  const _ShortcutsDialog();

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
      '编辑与视图',
      [
        ('撤销', 'Ctrl+Z'),
        ('重做', 'Ctrl+Y'),
        ('放大字号', 'Ctrl+='),
        ('缩小字号', 'Ctrl+-'),
        ('重置字号', 'Ctrl+0'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: const Text('快捷键'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _groups.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              Text(
                _groups[i].$1,
                style: textTheme.labelMedium?.copyWith(color: tokens.textMuted),
              ),
              const SizedBox(height: 8),
              for (final (label, keys) in _groups[i].$2)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(label, style: textTheme.bodySmall)),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}
