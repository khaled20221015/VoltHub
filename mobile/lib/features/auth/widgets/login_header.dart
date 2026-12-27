import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/volt_mark.dart';
import 'field_lines_painter.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.brandTop, c.brandBottom],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: CustomPaint(
                painter: FieldLinesPainter(
                  color: c.primary.withValues(alpha: 0.11),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 34),
                // The header shrinks when the keyboard opens. Scaling the brand
                // block down keeps it whole instead of overflowing its box.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      VoltMark(
                        size: 52,
                        color: c.primary,
                        glowColor: c.primary.withValues(alpha: 0.34),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'VoltHub',
                        style: TextStyle(
                          fontSize: 27,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Charging, under control.',
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.4,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
