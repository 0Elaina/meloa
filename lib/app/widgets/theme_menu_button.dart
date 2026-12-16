import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';

/// 顶栏快速切换配色预设与明暗模式的弹出菜单按钮
class ThemeMenuButton extends ConsumerWidget {
  const ThemeMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final tokens = context.meloaTokens;

    return PopupMenuButton<Object>(
      tooltip: '主题与外观',
      padding: EdgeInsets.zero,
      iconSize: 16,
      style: IconButton.styleFrom(
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(30, 30),
      ),
      icon: Icon(LucideIcons.palette, size: 15, color: tokens.textSecondary),
      onSelected: (value) {
        final notifier = ref.read(settingsControllerProvider.notifier);
        if (value is AppThemePreset) {
          unawaited(notifier.update((s) => s.copyWith(themePreset: value)));
        } else if (value is AppThemePreference) {
          unawaited(notifier.update((s) => s.copyWith(themeMode: value)));
        }
      },
      itemBuilder: (context) => [
        for (final preset in AppThemePreset.values)
          PopupMenuItem<Object>(
            value: preset,
            child: _MenuChoiceRow(
              label: preset.label,
              selected: settings.themePreset == preset,
            ),
          ),
        const PopupMenuDivider(),
        _buildModeItem(
          AppThemePreference.system,
          '跟随系统',
          LucideIcons.monitor,
          settings.themeMode,
        ),
        _buildModeItem(
          AppThemePreference.light,
          '浅色',
          LucideIcons.sun,
          settings.themeMode,
        ),
        _buildModeItem(
          AppThemePreference.dark,
          '深色',
          LucideIcons.moon,
          settings.themeMode,
        ),
      ],
    );
  }

  PopupMenuItem<Object> _buildModeItem(
    AppThemePreference value,
    String label,
    IconData icon,
    AppThemePreference current,
  ) {
    return PopupMenuItem<Object>(
      value: value,
      child: _MenuChoiceRow(
        label: label,
        icon: icon,
        selected: current == value,
      ),
    );
  }
}

class _MenuChoiceRow extends StatelessWidget {
  const _MenuChoiceRow({
    required this.label,
    required this.selected,
    this.icon,
  });

  final String label;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: tokens.textSecondary),
          const SizedBox(width: 8),
        ],
        Expanded(child: Text(label)),
        if (selected) Icon(LucideIcons.check, size: 14, color: tokens.accent),
      ],
    );
  }
}
