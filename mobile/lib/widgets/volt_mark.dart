
import 'dart:math' as math;

import 'package:flutter/material.dart';

class VoltMark extends StatelessWidget {
  const VoltMark({
    super.key,
    this.size = 44,
    required this.color,
    this.glowColor,
  });

  final double size;


  final Color color;

  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _VoltMarkPainter(color: color, glowColor: glowColor),
        isComplex: false,
      ),
    );
  }
}

class _VoltMarkPainter extends CustomPainter {
  _VoltMarkPainter({required this.color, this.glowColor});

  final Color color;
  final Color? glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (glowColor != null) {
      canvas.drawCircle(
        Offset(w / 2, h / 2),
        w * 0.62,
        Paint()
          ..color = glowColor!
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.22),
      );
    }

    // Pointy-top hexagon, inset slightly so the blur above does not clip.
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.5;
    final hex = Path();

    for (var i = 0; i < 6; i++) {
      final angle = (math.pi / 180) * (-90 + 60 * i);
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      i == 0 ? hex.moveTo(x, y) : hex.lineTo(x, y);
    }
    hex.close();

    // Lightning bolt, in fractions of the box so it scales with the hexagon.
    const boltPoints = <Offset>[
      Offset(0.585, 0.170),
      Offset(0.330, 0.545),
      Offset(0.470, 0.545),
      Offset(0.420, 0.845),
      Offset(0.672, 0.470),
      Offset(0.532, 0.470),
    ];

    final bolt = Path()
      ..moveTo(boltPoints.first.dx * w, boltPoints.first.dy * h);
    for (final p in boltPoints.skip(1)) {
      bolt.lineTo(p.dx * w, p.dy * h);
    }
    bolt.close();

    // The bolt is a hole in the hexagon, not a shape drawn on top of it.
    final mark = Path.combine(PathOperation.difference, hex, bolt);

    canvas.drawPath(mark, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_VoltMarkPainter old) =>
      old.color != color || old.glowColor != glowColor;
}
