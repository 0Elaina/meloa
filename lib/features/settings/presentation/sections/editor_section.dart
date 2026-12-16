import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/settings/presentation/widgets/settings_group_card.dart';

/// 编辑器排版设置分组: 正文字号与编辑区最大宽度 (拖动实时预览, 松手落盘)
class EditorSection extends ConsumerStatefulWidget {
  const EditorSection({super.key});

  @override
  ConsumerState<EditorSection> createState() => _EditorSectionState();
}

class _EditorSectionState extends ConsumerState<EditorSection> {
  static const List<double> _widthPresets = [720, 820, 1080];

  double? _draftFontSize;
  double? _draftMaxWidth;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final tokens = context.meloaTokens;

    final fontSize = _draftFontSize ?? settings.fontSize;
    final maxWidth = _draftMaxWidth ?? settings.editorMaxWidth;

    return SettingsGroupCard(
      title: '排版',
      children: [
        SettingsRow(
          title: '正文字号',
          subtitle: '控制编辑画布的基准字体大小',
          trailing: Text(
            '${fontSize.round()} px',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: tokens.accent),
          ),
          bottom: Slider(
            value: fontSize,
            min: AppSettingsBounds.minFontSize,
            max: AppSettingsBounds.maxFontSize,
            divisions:
                (AppSettingsBounds.maxFontSize - AppSettingsBounds.minFontSize)
                    .round(),
            onChanged: (value) => setState(() => _draftFontSize = value),
            onChangeEnd: (value) {
              setState(() => _draftFontSize = null);
              unawaited(
                notifier.update(
                  (s) => s.copyWith(fontSize: value.roundToDouble()),
                ),
              );
            },
          ),
        ),
        SettingsRow(
          title: '编辑区最大宽度',
          subtitle: '限制宽屏下正文排版的单行最大宽度',
          trailing: Text(
            '${maxWidth.round()} px',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: tokens.accent),
          ),
          bottom: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Slider(
                value: maxWidth,
                min: AppSettingsBounds.minEditorMaxWidth,
                max: AppSettingsBounds.maxEditorMaxWidth,
                divisions: 56,
                onChanged: (value) => setState(() => _draftMaxWidth = value),
                onChangeEnd: (value) {
                  final snapped = (value / 20).round() * 20.0;
                  setState(() => _draftMaxWidth = null);
                  unawaited(
                    notifier.update((s) => s.copyWith(editorMaxWidth: snapped)),
                  );
                },
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in _widthPresets)
                    ChoiceChip(
                      label: Text('${preset.round()} px'),
                      selected: maxWidth.round() == preset.round(),
                      onSelected: (_) {
                        setState(() => _draftMaxWidth = null);
                        unawaited(
                          notifier.update(
                            (s) => s.copyWith(editorMaxWidth: preset),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
