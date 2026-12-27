import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// A label on the left and a value on the right, with a line of space around it:
//   Charging                 1.79 JOD
//   Booking fee              0.50 JOD
//   Total paid               2.29 JOD      <- bold
//   Back in your wallet      1.70 JOD      <- tone: green

class DetailLine extends StatelessWidget {
  const DetailLine({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
    this.tone,
  });

  final String label;
  final String value;

  final bool bold;

  /// Colours the value: green for money coming back, red for a warning.
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final weight = bold ? FontWeight.w700 : FontWeight.w500;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13.5, fontWeight: weight, color: bold ? c.ink : c.muted),
            ),
          ),

          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: weight,
                  color: tone ?? c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
