import 'package:flutter/material.dart';

class GoogleLogo extends StatelessWidget {
  final double size;

  const GoogleLogo({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _GoogleLogoPainter());
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint paint = Paint()..style = PaintingStyle.fill;

    // Red
    paint.color = const Color(0xFFEA4335);
    final Path redPath = Path()
      ..moveTo(w * 0.5, h * 0.2)
      ..cubicTo(w * 0.63, h * 0.2, w * 0.74, h * 0.25, w * 0.82, h * 0.32)
      ..lineTo(w * 0.95, h * 0.19)
      ..cubicTo(w * 0.83, h * 0.07, w * 0.68, 0, w * 0.5, 0)
      ..cubicTo(w * 0.3, 0, w * 0.13, h * 0.11, w * 0.05, h * 0.28)
      ..lineTo(w * 0.21, h * 0.4)
      ..cubicTo(w * 0.25, h * 0.28, w * 0.36, h * 0.2, w * 0.5, h * 0.2);
    canvas.drawPath(redPath, paint);

    // Blue
    paint.color = const Color(0xFF4285F4);
    final Path bluePath = Path()
      ..moveTo(w * 0.98, h * 0.51)
      ..cubicTo(w * 0.98, h * 0.47, w * 0.97, h * 0.43, w * 0.96, h * 0.39)
      ..lineTo(w * 0.5, h * 0.39)
      ..lineTo(w * 0.5, h * 0.59)
      ..lineTo(w * 0.78, h * 0.59)
      ..cubicTo(w * 0.77, h * 0.66, w * 0.72, h * 0.73, w * 0.65, h * 0.78)
      ..lineTo(w * 0.81, h * 0.9)
      ..cubicTo(w * 0.91, h * 0.81, w * 0.98, h * 0.67, w * 0.98, h * 0.51);
    canvas.drawPath(bluePath, paint);

    // Yellow
    paint.color = const Color(0xFFFBBC05);
    final Path yellowPath = Path()
      ..moveTo(w * 0.21, h * 0.6)
      ..cubicTo(w * 0.2, h * 0.57, w * 0.19, h * 0.53, w * 0.19, h * 0.5)
      ..cubicTo(w * 0.19, h * 0.47, w * 0.2, h * 0.43, w * 0.21, h * 0.4)
      ..lineTo(w * 0.05, h * 0.28)
      ..cubicTo(w * 0.02, h * 0.35, 0, h * 0.42, 0, h * 0.5)
      ..cubicTo(0, h * 0.58, w * 0.02, h * 0.65, w * 0.05, h * 0.72)
      ..lineTo(w * 0.21, h * 0.6);
    canvas.drawPath(yellowPath, paint);

    // Green
    paint.color = const Color(0xFF34A853);
    final Path greenPath = Path()
      ..moveTo(w * 0.5, h * 0.8)
      ..cubicTo(w * 0.36, h * 0.8, w * 0.25, h * 0.72, w * 0.21, h * 0.6)
      ..lineTo(w * 0.05, h * 0.72)
      ..cubicTo(w * 0.13, h * 0.89, w * 0.3, h, w * 0.5, h)
      ..cubicTo(w * 0.68, h, w * 0.83, h * 0.91, w * 0.91, h * 0.78)
      ..lineTo(w * 0.75, h * 0.66)
      ..cubicTo(w * 0.7, h * 0.74, w * 0.61, h * 0.8, w * 0.5, h * 0.8);
    canvas.drawPath(greenPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
