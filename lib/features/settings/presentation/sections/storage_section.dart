import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/settings/presentation/widgets/settings_group_card.dart';

/// 文件与保存设置分组: 自动保存策略与本地图片相对目录配置
class StorageSection extends ConsumerStatefulWidget {
  const StorageSection({super.key});

  @override
  ConsumerState<StorageSection> createState() => _StorageSectionState();
}

class _StorageSectionState extends ConsumerState<StorageSection> {
  static const List<(int, String)> _delayOptions = [
    (500, '0.5 秒'),
    (1500, '1.5 秒'),
    (3000, '3 秒'),
    (5000, '5 秒'),
  ];

  late final TextEditingController _dirController;
  late final FocusNode _dirFocusNode;
  String? _dirError;

  @override
  void initState() {
    super.initState();
    final initialDir = ref.read(settingsControllerProvider).imageAssetsDir;
    _dirController = TextEditingController(text: initialDir);
    _dirFocusNode = FocusNode()..addListener(_handleDirFocusChange);
  }

  @override
  void dispose() {
    _dirFocusNode
      ..removeListener(_handleDirFocusChange)
      ..dispose();
    _dirController.dispose();
    super.dispose();
  }

  void _handleDirFocusChange() {
    if (!_dirFocusNode.hasFocus) {
      _commitImageAssetsDir();
    }
  }

  void _commitImageAssetsDir() {
    final raw = _dirController.text;
    final error = AppSettingsBounds.validateImageAssetsDir(raw);
    if (error != null) {
      setState(() => _dirError = error);
      return;
    }

    final normalized = AppSettingsBounds.normalizeImageAssetsDir(raw);
    if (_dirError != null) {
      setState(() => _dirError = null);
    }
    if (_dirController.text != normalized) {
      _dirController.text = normalized;
    }
    unawaited(
      ref
          .read(settingsControllerProvider.notifier)
          .update((s) => s.copyWith(imageAssetsDir: normalized)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);

    ref.listen(settingsControllerProvider.select((s) => s.imageAssetsDir), (
      _,
      next,
    ) {
      if (!_dirFocusNode.hasFocus && _dirController.text != next) {
        _dirController.text = next;
        if (_dirError != null) {
          setState(() => _dirError = null);
        }
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsGroupCard(
          title: '自动保存',
          children: [
            SettingsRow(
              title: '启用自动保存',
              subtitle: '停止输入一段时间后自动写入磁盘, 关闭后需手动 Ctrl+S 保存',
              trailing: Switch.adaptive(
                value: settings.autoSaveEnabled,
                onChanged: (enabled) => unawaited(
                  notifier.update((s) => s.copyWith(autoSaveEnabled: enabled)),
                ),
              ),
            ),
            SettingsRow(
              title: '自动保存延迟',
              subtitle: '停止输入后等待写入磁盘的防抖时间',
              bottom: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (delayMs, label) in _delayOptions)
                    ChoiceChip(
                      label: Text(label),
                      selected: settings.autoSaveDelayMs == delayMs,
                      onSelected: settings.autoSaveEnabled
                          ? (_) => unawaited(
                              notifier.update(
                                (s) => s.copyWith(autoSaveDelayMs: delayMs),
                              ),
                            )
                          : null,
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SettingsGroupCard(
          title: '本地图片',
          children: [
            SettingsRow(
              title: '图片保存目录',
              subtitle: '粘贴或插入图片时相对于当前 .md 文件的存放子目录 (如 assets 或 images/assets)',
              bottom: TextField(
                controller: _dirController,
                focusNode: _dirFocusNode,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: AppSettingsBounds.defaultImageAssetsDir,
                  errorText: _dirError,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (_dirError != null) {
                    setState(() => _dirError = null);
                  }
                },
                onSubmitted: (_) => _commitImageAssetsDir(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
