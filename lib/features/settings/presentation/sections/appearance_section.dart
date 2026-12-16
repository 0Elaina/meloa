import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/settings/presentation/widgets/settings_group_card.dart';

/// 外观设置分组: 明暗模式与实时配色缩略预览卡
class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final brightness = Theme.of(context).brightness;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsGroupCard(
          title: '显示模式',
          children: [
            SettingsRow(
              title: '明暗模式',
              subtitle: '同时作用于应用外壳与编辑画布',
              bottom: SegmentedButton<AppThemePreference>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: AppThemePreference.system,
                    icon: Icon(LucideIcons.monitor, size: 15),
                    label: Text('跟随系统'),
                  ),
                  ButtonSegment(
                    value: AppThemePreference.light,
                    icon: Icon(LucideIcons.sun, size: 15),
                    label: Text('浅色'),
                  ),
                  ButtonSegment(
                    value: AppThemePreference.dark,
                    icon: Icon(LucideIcons.moon, size: 15),
                    label: Text('深色'),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) => unawaited(
                  notifier.update(
                    (s) => s.copyWith(themeMode: selection.first),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SettingsGroupCard(
          title: '配色方案',
          children: [
            SettingsRow(
              title: '界面主题',
              subtitle: '按当前明暗模式实时预览配色效果',
              bottom: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final preset in AppThemePreset.values)
                    _ThemePreviewCard(
                      label: preset.label,
                      preview: MeloaThemeTokens.resolve(preset, brightness),
                      selected: settings.themePreset == preset,
                      onTap: () => unawaited(
                        notifier.update((s) => s.copyWith(themePreset: preset)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.label,
    required this.preview,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final MeloaThemeTokens preview;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MeloaMotion.fast,
          curve: MeloaMotion.easeOut,
          width: 148,
          decoration: BoxDecoration(
            color: selected ? tokens.accentSoft : tokens.sidebarBackground,
            borderRadius: MeloaRadius.card,
            border: Border.all(
              color: selected ? tokens.accent : tokens.borderSubtle,
              width: selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MiniEditorThumbnail(preview: preview),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    _ColorDot(color: preview.accent),
                    const SizedBox(width: 4),
                    _ColorDot(color: preview.secondaryAccent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: selected
                                  ? tokens.accent
                                  : tokens.textPrimary,
                            ),
                      ),
                    ),
                    if (selected)
                      Icon(LucideIcons.check, size: 14, color: tokens.accent),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniEditorThumbnail extends StatelessWidget {
  const _MiniEditorThumbnail({required this.preview});

  final MeloaThemeTokens preview;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      decoration: BoxDecoration(
        color: preview.canvasBackground,
        border: Border(bottom: BorderSide(color: preview.borderSubtle)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: preview.sidebarBackground,
              border: Border(right: BorderSide(color: preview.borderSubtle)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Bar(width: 18, height: 5, color: preview.accent),
                const SizedBox(height: 7),
                _Bar(width: 22, height: 4, color: preview.surfaceSelected),
                const SizedBox(height: 5),
                _Bar(width: 16, height: 4, color: preview.borderStrong),
                const SizedBox(height: 5),
                _Bar(width: 20, height: 4, color: preview.borderSubtle),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Bar(width: 48, height: 6, color: preview.headingPrimary),
                  const SizedBox(height: 6),
                  _Bar(width: 34, height: 4, color: preview.headingAccent),
                  const SizedBox(height: 6),
                  _Bar(width: 78, height: 4, color: preview.textMuted),
                  const SizedBox(height: 7),
                  Container(
                    width: 60,
                    height: 12,
                    decoration: BoxDecoration(
                      color: preview.quoteBackground,
                      borderRadius: BorderRadius.circular(3),
                      border: Border(
                        left: BorderSide(color: preview.accent, width: 2),
                      ),
                    ),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: _Bar(width: 28, height: 3, color: preview.codeText),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.height, required this.color});

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
