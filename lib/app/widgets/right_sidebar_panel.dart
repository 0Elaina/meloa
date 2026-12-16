import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/editor/presentation/editor_controller.dart';
import 'package:meloa/features/settings/presentation/settings_shell.dart';
import 'package:path/path.dart' as p;

/// 右侧栏内容面板: 当前文档属性, 保存状态与排版快捷入口
class RightSidebarPanel extends ConsumerWidget {
  const RightSidebarPanel({
    super.key,
    required this.onOpenSettings,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onZoomReset,
  });

  final ValueChanged<SettingsCategory> onOpenSettings;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.meloaTokens;
    final editorState = ref.watch(editorControllerProvider);
    final settings = ref.watch(settingsControllerProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 4, 8),
            child: Row(
              children: [
                Text(
                  '文档信息',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: tokens.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: '编辑器设置',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(LucideIcons.settings, size: 14),
                  onPressed: () => onOpenSettings(SettingsCategory.editor),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              children: [
                if (!editorState.hasDocument)
                  _InfoCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.fileText,
                            size: 20,
                            color: tokens.textMuted,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '打开文档后查看属性',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: tokens.textMuted),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  _InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MetaRow(label: '文件名', value: editorState.fileName),
                        const SizedBox(height: 10),
                        _MetaRow(
                          label: '保存状态',
                          value: editorState.hasExternalConflict
                              ? '外部冲突'
                              : editorState.isSaving
                              ? '保存中'
                              : editorState.isDirty
                              ? '未保存'
                              : '已保存',
                          valueColor: editorState.hasExternalConflict
                              ? tokens.warning
                              : editorState.isDirty
                              ? tokens.accent
                              : tokens.success,
                        ),
                        const SizedBox(height: 10),
                        _MetaRow(
                          label: '所在目录',
                          value: p.dirname(editorState.filePath!),
                          selectable: true,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                _InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '阅读排版',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            '字号',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: '缩小字号 (Ctrl+-)',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 24,
                              minHeight: 24,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(LucideIcons.zoomOut, size: 13),
                            onPressed: onZoomOut,
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 24),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: onZoomReset,
                            child: Text(
                              '${settings.fontSize.round()} px',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: tokens.textPrimary),
                            ),
                          ),
                          IconButton(
                            tooltip: '放大字号 (Ctrl+=)',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 24,
                              minHeight: 24,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(LucideIcons.zoomIn, size: 13),
                            onPressed: onZoomIn,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _MetaRow(
                        label: '最大行宽',
                        value: '${settings.editorMaxWidth.round()} px',
                      ),
                      const SizedBox(height: 6),
                      _MetaRow(
                        label: '自动保存',
                        value: settings.autoSaveEnabled ? '已开启' : '已关闭',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated.withValues(alpha: 0.65),
        borderRadius: MeloaRadius.control,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: child,
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.selectable = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final valueStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: valueColor ?? tokens.textPrimary,
      fontWeight: valueColor != null ? FontWeight.w600 : FontWeight.w400,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
        ),
        const SizedBox(height: 2),
        if (selectable)
          SelectableText(value, style: valueStyle)
        else
          Text(value, overflow: TextOverflow.ellipsis, style: valueStyle),
      ],
    );
  }
}
