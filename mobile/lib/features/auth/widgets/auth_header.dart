import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/volt_mark.dart';
import 'field_lines_painter.dart';

// The compact dark band used by the screens you reach from sign in.
// Shorter than LoginHeader and carries a back button, because these screens are
// a detour rather than the front door.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.height,
    required this.title,
    this.subtitle,
  });

  final double height;
  final String title;
  final String? subtitle;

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
                padding: const EdgeInsets.fromLTRB(12, 4, 28, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: Colors.white.withValues(alpha: 0.88),
                          iconSize: 22,
                          tooltip: 'Back',
                        ),
                        const Spacer(),
                        VoltMark(size: 28, color: c.primary),
                      ],
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 23,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                              color: Colors.white,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              subtitle!,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
