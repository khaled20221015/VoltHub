import 'dart:math' as math;

import 'package:flutter/material.dart';

class FieldLinesPainter extends CustomPainter {
  FieldLinesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final origin = Offset(size.width * -0.08, size.height * 1.25);

    for (var i = 1; i <= 6; i++) {
      canvas.drawCircle(origin, size.height * (0.32 * i), paint);
    }

    canvas.drawArc(
      Rect.fromCircle(center: origin, radius: size.height * 1.28),
      -math.pi / 2,
      math.pi / 2,
      false,
      paint..color = color.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(FieldLinesPainter old) => old.color != color;
}
