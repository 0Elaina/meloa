import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/sidebar_toggle_button.dart';
import 'package:motor/motor.dart';

/// 同步推拉式物理弹簧侧栏容器: 宽度真实弹簧过渡并与画布 1:1 联动, 过渡期通知外部冻结 WebView 重排
class ResizableSidePanel extends StatefulWidget {
  const ResizableSidePanel({
    super.key,
    required this.side,
    required this.visible,
    required this.width,
    required this.minWidth,
    required this.maxWidth,
    required this.onResizeEnd,
    required this.child,
    this.onTransitionChanged,
  });

  final SidePanelSide side;
  final bool visible;
  final double width;
  final double minWidth;
  final double maxWidth;
  final ValueChanged<double> onResizeEnd;
  final ValueChanged<bool>? onTransitionChanged;
  final Widget child;

  @override
  State<ResizableSidePanel> createState() => _ResizableSidePanelState();
}

class _ResizableSidePanelState extends State<ResizableSidePanel> {
  double? _dragWidth;
  bool _sashHovered = false;
  bool _isAnimating = false;
  bool _reportedActive = false;
  late bool _keepMounted;

  @override
  void initState() {
    super.initState();
    _keepMounted = widget.visible;
  }

  @override
  void didUpdateWidget(covariant ResizableSidePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !_keepMounted) {
      _keepMounted = true;
    }
  }

  @override
  void dispose() {
    if (_reportedActive) {
      widget.onTransitionChanged?.call(false);
    }
    super.dispose();
  }

  double get _effectiveWidth =>
      (_dragWidth ?? widget.width).clamp(widget.minWidth, widget.maxWidth);

  void _syncTransitionActive() {
    final active = _isAnimating || _dragWidth != null;
    if (active == _reportedActive) {
      return;
    }
    _reportedActive = active;
    final callback = widget.onTransitionChanged;
    if (callback == null) {
      return;
    }
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      scheduleMicrotask(() => callback(active));
    } else {
      callback(active);
    }
  }

  void _handleDragStart(DragStartDetails _) {
    setState(() => _dragWidth = widget.width);
    _syncTransitionActive();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    final delta = widget.side == SidePanelSide.left
        ? details.delta.dx
        : -details.delta.dx;
    setState(() {
      _dragWidth = (_effectiveWidth + delta).clamp(
        widget.minWidth,
        widget.maxWidth,
      );
    });
  }

  void _handleDragEnd(DragEndDetails _) {
    final finalWidth = _dragWidth;
    if (finalWidth == null) {
      return;
    }
    setState(() => _dragWidth = null);
    _syncTransitionActive();
    widget.onResizeEnd(finalWidth);
  }

  void _handleDragCancel() {
    if (_dragWidth != null) {
      setState(() => _dragWidth = null);
      _syncTransitionActive();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final isDragging = _dragWidth != null;
    final expandedWidth = _effectiveWidth;
    final targetWidth = widget.visible ? expandedWidth : 0.0;

    final sash = MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _sashHovered = true),
      onExit: (_) => setState(() => _sashHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: _handleDragStart,
        onHorizontalDragUpdate: _handleDragUpdate,
        onHorizontalDragEnd: _handleDragEnd,
        onHorizontalDragCancel: _handleDragCancel,
        child: SizedBox(
          width: 6,
          height: double.infinity,
          child: Center(
            child: AnimatedContainer(
              duration: MeloaMotion.fast,
              width: (_sashHovered || isDragging) ? 2 : 0,
              height: double.infinity,
              decoration: BoxDecoration(
                color: (_sashHovered || isDragging)
                    ? tokens.accent.withValues(alpha: 0.72)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );

    final content = Row(
      children: [
        if (widget.side == SidePanelSide.right) sash,
        Expanded(child: widget.child),
        if (widget.side == SidePanelSide.left) sash,
      ],
    );

    return SingleMotionBuilder(
      value: targetWidth,
      motion: isDragging ? const Motion.instant() : MeloaMotion.panelSpring,
      onAnimationStatusChanged: (status) {
        final animating = status.isAnimating;
        if (_isAnimating != animating) {
          _isAnimating = animating;
          _syncTransitionActive();
        }
        if (!animating && !widget.visible && _keepMounted && mounted) {
          setState(() => _keepMounted = false);
        }
      },
      child: content,
      builder: (context, animatedWidth, child) {
        final width = animatedWidth.clamp(0.0, expandedWidth);
        if (!_keepMounted && width <= 0.5) {
          return const SizedBox.shrink();
        }
        final opacity = (width / (expandedWidth * 0.55)).clamp(0.0, 1.0);
        return SizedBox(
          width: width,
          child: IgnorePointer(
            ignoring: !widget.visible,
            child: ExcludeSemantics(
              excluding: !widget.visible,
              child: FocusScope(
                canRequestFocus: widget.visible,
                skipTraversal: !widget.visible,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: widget.side == SidePanelSide.left
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    minWidth: expandedWidth,
                    maxWidth: expandedWidth,
                    child: Opacity(opacity: opacity, child: child),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 过渡期尺寸冻结容器: 保持子树拓扑恒定, 在侧栏推拉或拖拽期间锁定 WebView 纹理尺寸, 落定后一次性同步
class FrozenSizeGuard extends StatefulWidget {
  const FrozenSizeGuard({
    super.key,
    required this.freezeListenable,
    required this.child,
  });

  final ValueListenable<bool> freezeListenable;
  final Widget child;

  @override
  State<FrozenSizeGuard> createState() => _FrozenSizeGuardState();
}

class _FrozenSizeGuardState extends State<FrozenSizeGuard> {
  Size? _lastUnfrozenSize;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.freezeListenable,
      child: widget.child,
      builder: (context, frozen, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final current = constraints.biggest;
            if (!frozen && current.width > 0 && current.height > 0) {
              _lastUnfrozenSize = current;
            }
            final effective = (frozen && _lastUnfrozenSize != null)
                ? _lastUnfrozenSize!
                : current;
            return ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minWidth: effective.width,
                maxWidth: effective.width,
                minHeight: effective.height,
                maxHeight: effective.height,
                child: child,
              ),
            );
          },
        );
      },
    );
  }
}
