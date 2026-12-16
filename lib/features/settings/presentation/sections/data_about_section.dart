import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/feedback/app_notifier.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/core/webview/webview_environment_provider.dart';
import 'package:meloa/features/settings/presentation/widgets/settings_group_card.dart';

/// 数据目录, 运行状态与重置默认设置分组
class DataAboutSection extends ConsumerWidget {
  const DataAboutSection({super.key});

  Future<void> _copyPath(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
    AppNotifier.showInfo('已复制路径');
  }

  Future<void> _openDirectoryInExplorer(String dirPath) async {
    try {
      await Process.start('explorer.exe', [dirPath]);
    } catch (_) {
      AppNotifier.showError('无法打开目录: $dirPath');
    }
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final tokens = context.meloaTokens;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('恢复默认设置'),
        content: const Text('将重置外观, 编辑器排版与保存配置为默认值, 不会影响本地文档与窗口尺寸'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: tokens.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('确认重置'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    final saved = await ref
        .read(settingsControllerProvider.notifier)
        .update((s) => s.resetPreferences());
    if (saved) {
      AppNotifier.showSuccess('已恢复默认设置');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paths = ref.watch(appPathsProvider);
    final webViewEnv = ref.watch(webViewEnvironmentProvider);
    final tokens = context.meloaTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsGroupCard(
          title: '本地数据',
          children: [
            _PathRow(
              title: '数据目录',
              path: paths.dataDir.path,
              onCopy: () => unawaited(_copyPath(paths.dataDir.path)),
              onOpenDir: Platform.isWindows
                  ? () =>
                        unawaited(_openDirectoryInExplorer(paths.dataDir.path))
                  : null,
            ),
            _PathRow(
              title: '配置文件',
              path: paths.settingsFile.path,
              onCopy: () => unawaited(_copyPath(paths.settingsFile.path)),
            ),
            _PathRow(
              title: '默认工作区',
              path: paths.defaultWorkspaceDir.path,
              onCopy: () =>
                  unawaited(_copyPath(paths.defaultWorkspaceDir.path)),
              onOpenDir: Platform.isWindows
                  ? () => unawaited(
                      _openDirectoryInExplorer(paths.defaultWorkspaceDir.path),
                    )
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 20),
        SettingsGroupCard(
          title: '系统与重置',
          children: [
            if (Platform.isWindows)
              SettingsRow(
                title: 'WebView2 环境',
                subtitle: webViewEnv != null
                    ? '已隔离至 data/webview2'
                    : '未检测到系统 Runtime',
                trailing: Text(
                  webViewEnv != null ? '正常' : '不可用',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: webViewEnv != null ? tokens.success : tokens.warning,
                  ),
                ),
              ),
            SettingsRow(
              title: '版本',
              trailing: Text(
                'Meloa 0.1.0',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
              ),
            ),
            SettingsRow(
              title: '恢复默认设置',
              subtitle: '重置外观, 排版与保存选项, 不删除本地文档',
              trailing: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: tokens.danger),
                onPressed: () => unawaited(_confirmReset(context, ref)),
                icon: const Icon(LucideIcons.rotateCcw, size: 15),
                label: const Text('恢复默认'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PathRow extends StatelessWidget {
  const _PathRow({
    required this.title,
    required this.path,
    required this.onCopy,
    this.onOpenDir,
  });

  final String title;
  final String path;
  final VoidCallback onCopy;
  final VoidCallback? onOpenDir;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return SettingsRow(
      title: title,
      subtitle: path,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: '复制路径',
            visualDensity: VisualDensity.compact,
            icon: Icon(LucideIcons.copy, size: 15, color: tokens.textSecondary),
            onPressed: onCopy,
          ),
          if (onOpenDir != null)
            IconButton(
              tooltip: '在资源管理器中打开',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                LucideIcons.folderOpen,
                size: 15,
                color: tokens.textSecondary,
              ),
              onPressed: onOpenDir,
            ),
        ],
      ),
    );
  }
}
