import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/sidebar_toggle_button.dart';
import 'package:motor/motor.dart';

/// 零逐帧重排的物理弹簧侧栏容器: 占位一步到位避免 WebView2 频繁重建纹理, 内容以纯 GPU 弹簧滑入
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
  });

  final SidePanelSide side;
  final bool visible;
  final double width;
  final double minWidth;
  final double maxWidth;
  final ValueChanged<double> onResizeEnd;
  final Widget child;

  @override
  State<ResizableSidePanel> createState() => _ResizableSidePanelState();
}

class _ResizableSidePanelState extends State<ResizableSidePanel> {
  static const double _slideDistance = 18.0;

  double? _dragWidth;
  bool _sashHovered = false;
  late bool _mountedPanel;

  @override
  void initState() {
    super.initState();
    _mountedPanel = widget.visible;
  }

  @override
  void didUpdateWidget(covariant ResizableSidePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !_mountedPanel) {
      _mountedPanel = true;
    }
  }

  double get _effectiveWidth =>
      (_dragWidth ?? widget.width).clamp(widget.minWidth, widget.maxWidth);

  void _handleDragStart(DragStartDetails _) {
    setState(() => _dragWidth = widget.width);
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
    widget.onResizeEnd(finalWidth);
  }

  void _handleDragCancel() {
    if (_dragWidth != null) {
      setState(() => _dragWidth = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedPanel) {
      return const SizedBox.shrink();
    }

    final tokens = context.meloaTokens;
    final isDragging = _dragWidth != null;
    final slideSign = widget.side == SidePanelSide.left ? -1.0 : 1.0;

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

    return SizedBox(
      width: _effectiveWidth,
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: ExcludeSemantics(
          excluding: !widget.visible,
          child: FocusScope(
            canRequestFocus: widget.visible,
            skipTraversal: !widget.visible,
            child: ClipRect(
              child: SingleMotionBuilder(
                from: 0.0,
                value: widget.visible ? 1.0 : 0.0,
                motion: widget.visible
                    ? MeloaMotion.panelSpring
                    : MeloaMotion.interactiveSpring,
                onAnimationStatusChanged: (status) {
                  if (!status.isAnimating && !widget.visible && mounted) {
                    setState(() => _mountedPanel = false);
                  }
                },
                child: content,
                builder: (context, progress, child) {
                  final clamped = progress.clamp(0.0, 1.0);
                  final dx = slideSign * _slideDistance * (1.0 - clamped);
                  return Opacity(
                    opacity: clamped,
                    child: Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
