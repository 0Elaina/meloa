import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:window_manager/window_manager.dart';

/// Windows 桌面自定义无边框紧凑标题栏, 默认透明通顶并与窗口尺寸防抖持久化联动
class DesktopTitleBar extends ConsumerStatefulWidget {
  const DesktopTitleBar({
    super.key,
    this.leading,
    this.center,
    this.backgroundColor,
    this.showBottomBorder = false,
  });

  static const double height = 38;

  /// 左侧自定义插槽, 未传时展示轻量品牌标识
  final Widget? leading;

  /// 中间扩展插槽, 后续直接承接多标签页栏
  final Widget? center;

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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.feather, size: 14, color: tokens.accent),
                      const SizedBox(width: 7),
                      Text(
                        'Meloa',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
          ),
          Expanded(
            child: DragToMoveArea(
              child: SizedBox(
                height: double.infinity,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: widget.center ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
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
