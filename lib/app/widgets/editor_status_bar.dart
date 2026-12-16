import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/features/editor/presentation/editor_controller.dart';
import 'package:meloa/features/settings/presentation/settings_shell.dart';
import 'package:path/path.dart' as p;

/// 桌面端底部极简状态栏: 展示保存状态, 路径摘要, 字号快捷缩放与外观入口
class EditorStatusBar extends ConsumerWidget {
  const EditorStatusBar({
    super.key,
    required this.onZoomReset,
    required this.onOpenSettings,
    required this.onShowShortcuts,
  });

  static const double height = 26;

  final VoidCallback onZoomReset;
  final ValueChanged<SettingsCategory> onOpenSettings;
  final VoidCallback onShowShortcuts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.meloaTokens;
    final editorState = ref.watch(editorControllerProvider);
    final settings = ref.watch(settingsControllerProvider);

    final (
      IconData? statusIcon,
      Color statusColor,
      String statusText,
    ) = !editorState.hasDocument
        ? (null, tokens.textMuted, '就绪')
        : editorState.hasExternalConflict
        ? (LucideIcons.triangleAlert, tokens.warning, '磁盘文件存在外部修改')
        : editorState.isSaving
        ? (null, tokens.accent, '正在保存...')
        : editorState.isDirty
        ? (null, tokens.accent, '未保存')
        : (null, tokens.textMuted, '已保存');

    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            if (statusIcon != null) ...[
              Icon(statusIcon, size: 12, color: statusColor),
              const SizedBox(width: 5),
            ],
            Text(
              statusText,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: statusColor),
            ),
            if (editorState.hasDocument) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '·',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                ),
              ),
              Expanded(
                child: Text(
                  p.dirname(editorState.filePath!),
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: tokens.textMuted),
                ),
              ),
            ] else
              const Spacer(),
            _StatusBarButton(
              tooltip: '切换主题配色',
              onTap: () => onOpenSettings(SettingsCategory.appearance),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: tokens.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    settings.themePreset.label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            _StatusBarButton(
              tooltip: '点击重置字号 (Ctrl+0)',
              onTap: onZoomReset,
              child: Text(
                '${settings.fontSize.round()} px',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 2),
            _StatusBarButton(
              tooltip: '快捷键一览',
              onTap: onShowShortcuts,
              child: Icon(
                LucideIcons.keyboard,
                size: 12,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(width: 2),
            _StatusBarButton(
              tooltip: '设置 (Ctrl+,)',
              onTap: () => onOpenSettings(SettingsCategory.appearance),
              child: Icon(
                LucideIcons.settings,
                size: 12,
                color: tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBarButton extends StatefulWidget {
  const _StatusBarButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_StatusBarButton> createState() => _StatusBarButtonState();
}

class _StatusBarButtonState extends State<_StatusBarButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: MeloaMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _hovered ? tokens.surfaceHover : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
