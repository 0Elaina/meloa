import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';

/// 通用设置分组卡片, 统一圆角容器与行间分割线
class SettingsGroupCard extends StatelessWidget {
  const SettingsGroupCard({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title!,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: tokens.textSecondary),
            ),
          ),
        ],
        Container(
          decoration: BoxDecoration(
            color: tokens.surfaceElevated.withValues(alpha: 0.84),
            borderRadius: MeloaRadius.card,
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: tokens.borderSubtle,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 通用设置项行容器, 支持右侧轻量控件与下方扩展控件 (如滑块, 输入框)
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.bodyMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 16), trailing!],
            ],
          ),
          if (bottom != null) ...[const SizedBox(height: 12), bottom!],
        ],
      ),
    );
  }
}
