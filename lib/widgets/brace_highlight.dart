import 'package:flutter/material.dart';

class BraceHighlight extends StatelessWidget {
  const BraceHighlight({
    super.key,
    required this.color,
    this.radius = 12,
    this.thickness = 4,
    this.wrapWidth = 24,
  });

  final Color color;
  final double radius;
  final double thickness;
  final double wrapWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BracePainter(
        color: color,
        radius: radius,
        thickness: thickness,
        wrapWidth: wrapWidth,
      ),
    );
  }
}

class _BracePainter extends CustomPainter {
  _BracePainter({
    required this.color,
    required this.radius,
    required this.thickness,
    required this.wrapWidth,
  });

  final Color color;
  final double radius;
  final double thickness;
  final double wrapWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final path = Path();
    final half = thickness / 2;
    final tipX = thickness + wrapWidth;
    path.moveTo(tipX, half);
    if (tipX > radius) path.lineTo(radius, 0);
    path.arcToPoint(Offset(0, radius), radius: Radius.circular(radius), clockwise: false);
    path.lineTo(0, size.height - radius);
    path.arcToPoint(Offset(radius, size.height), radius: Radius.circular(radius), clockwise: false);
    path.lineTo(tipX, size.height - half);
    if (tipX > radius) path.lineTo(radius, size.height - thickness);
    path.arcToPoint(
      Offset(thickness, size.height - radius),
      radius: Radius.circular(radius - thickness),
      clockwise: true,
    );
    path.lineTo(thickness, radius);
    path.arcToPoint(Offset(radius, thickness), radius: Radius.circular(radius - thickness), clockwise: true);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BracePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.thickness != thickness ||
        oldDelegate.wrapWidth != wrapWidth;
  }
}
