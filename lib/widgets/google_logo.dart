import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The multicolour Google "G", drawn in code (no asset needed).
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GooglePainter()),
    );
  }
}

class _GooglePainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.2;
    final rect = Rect.fromCircle(
      center: Offset(s / 2, s / 2),
      radius: (s - stroke) / 2,
    );
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    double deg(double d) => d * math.pi / 180;

    // Angles measured clockwise from 3 o'clock.
    canvas.drawArc(rect, deg(-40), deg(40), false, p(_blue));
    canvas.drawArc(rect, deg(0), deg(45), false, p(_blue));
    canvas.drawArc(rect, deg(45), deg(90), false, p(_green));
    canvas.drawArc(rect, deg(135), deg(90), false, p(_yellow));
    canvas.drawArc(rect, deg(225), deg(95), false, p(_red));

    // Horizontal bar of the "G".
    canvas.drawRect(
      Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2 - stroke * 0.1, stroke),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
