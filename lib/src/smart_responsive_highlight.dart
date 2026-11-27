import 'package:material_ui/material_ui.dart';

/// Paints a colored border over a rect (typically a render object's bounds).
class SmartResponsiveHighlight extends StatelessWidget {
  /// Creates a highlight painter for [rect].
  const SmartResponsiveHighlight({
    super.key,
    required this.rect,
    this.color = const Color(0xFFE53935),
    this.strokeWidth = 3,
  });

  /// Global (or overlay-local) rectangle to outline.
  final Rect rect;

  /// Border color.
  final Color color;

  /// Border stroke width.
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _HighlightPainter(
          rect: rect,
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _HighlightPainter extends CustomPainter {
  _HighlightPainter({
    required this.rect,
    required this.color,
    required this.strokeWidth,
  });

  final Rect rect;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawRect(rect.inflate(2), paint);

    final fill = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    canvas.drawRect(rect.inflate(2), fill);
  }

  @override
  bool shouldRepaint(covariant _HighlightPainter oldDelegate) {
    return oldDelegate.rect != rect ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
