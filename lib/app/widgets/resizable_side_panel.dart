import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/app/widgets/sidebar_toggle_button.dart';

/// 平滑折叠与拖拽调宽的通用侧栏容器, 拖拽期间零帧延迟, 松手后交由外部持久化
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
  double? _dragWidth;
  bool _sashHovered = false;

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
    final tokens = context.meloaTokens;
    final isDragging = _dragWidth != null;
    final targetWidth = widget.visible ? _effectiveWidth : 0.0;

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

    return AnimatedContainer(
      duration: isDragging ? Duration.zero : MeloaMotion.normal,
      curve: MeloaMotion.spring,
      width: targetWidth,
      child: ClipRect(
        child: OverflowBox(
          alignment: widget.side == SidePanelSide.left
              ? Alignment.centerRight
              : Alignment.centerLeft,
          minWidth: _effectiveWidth,
          maxWidth: _effectiveWidth,
          child: Row(
            children: [
              if (widget.side == SidePanelSide.right) sash,
              Expanded(child: widget.child),
              if (widget.side == SidePanelSide.left) sash,
            ],
          ),
        ),
      ),
    );
  }
}
