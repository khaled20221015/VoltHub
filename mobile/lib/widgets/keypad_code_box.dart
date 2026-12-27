import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// The 6 digit code a driver types on the station keypad, one box per digit,

//   KEYPAD CODE
//   [4] [8] [2] [9] [1] [3]
//   Type it on the station keypad, then press #.

class KeypadCodeBox extends StatelessWidget {
  const KeypadCodeBox({super.key, required this.code, this.note, this.large = false});

  static const howToUse = 'Type it on the station keypad, then press #.';

  final String code;

  final String? note;

  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final boxWidth = large ? 42.0 : 32.0;
    final boxHeight = large ? 52.0 : 40.0;
    final digitSize = large ? 26.0 : 20.0;

    return Container(
      padding: EdgeInsets.fromLTRB(14, 12, 14, large ? 14 : 12),
      decoration: BoxDecoration(
        color: c.primaryWash,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.primary.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.dialpad_rounded, size: 16, color: c.primary),
              const SizedBox(width: 6),
              Text(
                'KEYPAD CODE',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: c.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: large ? 12 : 10),

          // Read out as "Keypad code 4 8 2 9 1 3" rather than six lone digits.
          Semantics(
            label: 'Keypad code ${code.split('').join(' ')}',
            excludeSemantics: true,
            child: Row(
              children: [
                for (var i = 0; i < code.length; i++) ...[
                  if (i > 0) SizedBox(width: large ? 8 : 6),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: boxWidth),
                      child: Container(
                        height: boxHeight,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: c.outlineStrong),
                        ),
                        child: Text(
                          code[i],
                          style: TextStyle(
                            fontSize: digitSize,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: large ? 12 : 10),

          Text(
            note ?? howToUse,
            style: TextStyle(fontSize: 13, height: 1.45, color: c.inkSoft),
          ),
        ],
      ),
    );
  }
}
