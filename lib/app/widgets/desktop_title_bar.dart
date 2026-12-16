import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/meloa_brand_mark.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:window_manager/window_manager.dart';

/// Windows 桌面自定义无边框紧凑标题栏, 独立划分品牌/菜单栏/可拖拽居中区与窗口控制按钮
class DesktopTitleBar extends ConsumerStatefulWidget {
  const DesktopTitleBar({
    super.key,
    this.leading,
    this.leadingAction,
    this.menuBar,
    this.center,
    this.trailing,
    this.backgroundColor,
    this.showBottomBorder = false,
  });

  static const double height = 40;

  /// 左侧可拖拽品牌插槽
  final Widget? leading;

  /// 左侧紧邻品牌的交互操作插槽 (如左侧栏开关, 位于拖拽区外)
  final Widget? leadingAction;

  /// 原生应用菜单栏插槽 (置于拖拽区外, 避免菜单悬停/点击与窗口拖拽冲突)
  final Widget? menuBar;

  /// 中间可拖拽居中插槽, 展示当前文档状态或未来标签栏
  final Widget? center;

  /// 窗口按钮左侧的可选辅助操作插槽
  final Widget? trailing;

  /// 自定义背景色, 默认透明与底层画布无缝融合
  final Color? backgroundColor;

  /// 是否显示底部分割线, 默认关闭保持通顶一体
  final bool showBottomBorder;

  @override
  ConsumerState<DesktopTitleBar> createState() => _DesktopTitleBarState();
}

class _DesktopTitleBarState extends ConsumerState<DesktopTitleBar>
    with WindowListener {
  bool _isMaximized = false;
  Timer? _persistTimer;

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows) {
      windowManager.addListener(this);
      _syncMaximizedState();
    }
  }

  @override
  void dispose() {
    _persistTimer?.cancel();
    if (Platform.isWindows) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  Future<void> _syncMaximizedState() async {
    final maximized = await windowManager.isMaximized();
    if (mounted && maximized != _isMaximized) {
      setState(() => _isMaximized = maximized);
    }
  }

  void _scheduleWindowBoundsSave() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 400), () async {
      final maximized = await windowManager.isMaximized();
      if (!mounted) {
        return;
      }
      if (maximized) {
        await ref
            .read(settingsControllerProvider.notifier)
            .update((s) => s.copyWith(windowMaximized: true));
        return;
      }
      final size = await windowManager.getSize();
      if (!mounted) {
        return;
      }
      await ref
          .read(settingsControllerProvider.notifier)
          .update(
            (s) => s.copyWith(
              windowWidth: size.width,
              windowHeight: size.height,
              windowMaximized: false,
            ),
          );
    });
  }

  @override
  void onWindowMaximize() {
    if (mounted) {
      setState(() => _isMaximized = true);
    }
    _scheduleWindowBoundsSave();
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) {
      setState(() => _isMaximized = false);
    }
    _scheduleWindowBoundsSave();
  }

  @override
  void onWindowResized() {
    _scheduleWindowBoundsSave();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final brightness = Theme.of(context).brightness;

    return Container(
      height: DesktopTitleBar.height,
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.transparent,
        border: widget.showBottomBorder
            ? Border(bottom: BorderSide(color: tokens.borderSubtle))
            : null,
      ),
      child: Row(
        children: [
          DragToMoveArea(
            child:
                widget.leading ??
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 0, 8, 0),
                  child: MeloaBrandMark(size: 16),
                ),
          ),
          if (widget.leadingAction != null) ...[
            widget.leadingAction!,
            const SizedBox(width: 4),
          ],
          if (widget.menuBar != null) widget.menuBar!,
          Expanded(
            child: DragToMoveArea(
              child: SizedBox(
                height: double.infinity,
                child: Center(child: widget.center ?? const SizedBox.shrink()),
              ),
            ),
          ),
          if (widget.trailing != null) widget.trailing!,
          WindowCaptionButton.minimize(
            brightness: brightness,
            onPressed: () => windowManager.minimize(),
          ),
          if (_isMaximized)
            WindowCaptionButton.unmaximize(
              brightness: brightness,
              onPressed: () => windowManager.unmaximize(),
            )
          else
            WindowCaptionButton.maximize(
              brightness: brightness,
              onPressed: () => windowManager.maximize(),
            ),
          WindowCaptionButton.close(
            brightness: brightness,
            onPressed: () => windowManager.close(),
          ),
        ],
      ),
    );
  }
}
