import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/layout/app_breakpoints.dart';
import 'package:meloa/features/settings/presentation/sections/appearance_section.dart';
import 'package:meloa/features/settings/presentation/sections/data_about_section.dart';
import 'package:meloa/features/settings/presentation/sections/editor_section.dart';
import 'package:meloa/features/settings/presentation/sections/storage_section.dart';
import 'package:motor/motor.dart';

/// 通用设置中心的一级功能分组 (后续快捷键, 工作区, 导出等模块可按序扩展)
enum SettingsCategory {
  appearance('外观', LucideIcons.palette),
  editor('编辑器', LucideIcons.type),
  storage('文件与保存', LucideIcons.hardDrive),
  data('数据与关于', LucideIcons.database);

  const SettingsCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// 双端自适应通用设置中心内容外壳
class SettingsShell extends StatefulWidget {
  const SettingsShell({
    super.key,
    this.initialCategory = SettingsCategory.appearance,
    this.isDialog = false,
  });

  final SettingsCategory initialCategory;
  final bool isDialog;

  @override
  State<SettingsShell> createState() => _SettingsShellState();
}

class _SettingsShellState extends State<SettingsShell> {
  late SettingsCategory _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  Widget _buildActiveSection() {
    return switch (_selectedCategory) {
      SettingsCategory.appearance => const AppearanceSection(
        key: ValueKey(SettingsCategory.appearance),
      ),
      SettingsCategory.editor => const EditorSection(
        key: ValueKey(SettingsCategory.editor),
      ),
      SettingsCategory.storage => const StorageSection(
        key: ValueKey(SettingsCategory.storage),
      ),
      SettingsCategory.data => const DataAboutSection(
        key: ValueKey(SettingsCategory.data),
      ),
    };
  }

  Widget _buildAnimatedContent({required EdgeInsets padding}) {
    return AnimatedSwitcher(
      duration: MeloaMotion.normal,
      switchInCurve: MeloaMotion.spring,
      switchOutCurve: MeloaMotion.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: SingleChildScrollView(
        key: ValueKey(_selectedCategory),
        padding: padding,
        child: _buildActiveSection(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    if (context.isCompactLayout) {
      return Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                for (final category in SettingsCategory.values) ...[
                  ChoiceChip(
                    avatar: Icon(category.icon, size: 15),
                    label: Text(category.label),
                    selected: _selectedCategory == category,
                    onSelected: (_) =>
                        setState(() => _selectedCategory = category),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: tokens.borderSubtle),
          Expanded(
            child: _buildAnimatedContent(padding: const EdgeInsets.all(16)),
          ),
        ],
      );
    }

    return Row(
      children: [
        Container(
          width: 196,
          decoration: BoxDecoration(
            color: tokens.sidebarBackground.withValues(alpha: 0.72),
            border: Border(right: BorderSide(color: tokens.borderSubtle)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 16, 14),
                child: Text(
                  '设置',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: [
                    for (final category in SettingsCategory.values)
                      _NavTile(
                        category: category,
                        selected: _selectedCategory == category,
                        onTap: () =>
                            setState(() => _selectedCategory = category),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: tokens.canvasBackground.withValues(alpha: 0.84),
            child: Column(
              children: [
                Container(
                  height: 52,
                  padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: tokens.borderSubtle),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectedCategory.label,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      if (widget.isDialog)
                        IconButton(
                          tooltip: '关闭 (Esc)',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            LucideIcons.x,
                            size: 16,
                            color: tokens.textSecondary,
                          ),
                          onPressed: () {
                            FocusScope.of(context).unfocus();
                            Navigator.of(context).pop();
                          },
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _buildAnimatedContent(
                    padding: const EdgeInsets.all(24),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NavTile extends StatefulWidget {
  const _NavTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final SettingsCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: MeloaMotion.fast,
            curve: MeloaMotion.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: widget.selected
                  ? tokens.accentSoft
                  : _hovered
                  ? tokens.surfaceHover.withValues(alpha: 0.72)
                  : Colors.transparent,
              borderRadius: MeloaRadius.control,
            ),
            child: Row(
              children: [
                SingleMotionBuilder(
                  value: widget.selected ? 14.0 : 0.0,
                  motion: MeloaMotion.interactiveSpring,
                  builder: (_, indicatorHeight, _) => Container(
                    width: 3,
                    height: indicatorHeight.clamp(0.0, 16.0),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: tokens.accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Icon(
                  widget.category.icon,
                  size: 15.5,
                  color: widget.selected ? tokens.accent : tokens.textSecondary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    widget.category.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: widget.selected
                          ? tokens.accent
                          : tokens.textPrimary,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
