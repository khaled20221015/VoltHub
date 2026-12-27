import 'package:flutter/material.dart';

import '../../../core/charger.dart';
import '../../../theme/app_colors.dart';

class ChargerPin extends StatelessWidget {
  const ChargerPin({super.key, required this.type});

  final ChargerType type;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isHome = type == ChargerType.home;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: c.primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.30),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            isHome ? Icons.home_rounded : Icons.ev_station_rounded,
            size: 20,
            color: c.onPrimary,
          ),
        ),
        // The little tail that points at the exact spot.
        Transform.translate(
          offset: const Offset(0, -3),
          child: CustomPaint(
            size: const Size(12, 9),
            painter: _TailPainter(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  _TailPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.color != color;
}
