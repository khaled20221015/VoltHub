import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// Five big stars to tap, with a word under them for the one picked.
//
//   ★ ★ ★ ★ ☆
//      Good
//
// Used by: RatingSheet.
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, required this.onChanged});

  /// 0 while nothing is picked yet, then 1 to 5.
  final int value;

  final ValueChanged<int> onChanged;

  static const words = ['Tap a star', 'Terrible', 'Bad', 'Okay', 'Good', 'Excellent'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                key: ValueKey('star-$i'),
                tooltip: '$i star${i == 1 ? '' : 's'}',
                onPressed: () => onChanged(i),
                iconSize: 40,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                icon: Icon(
                  i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: i <= value ? c.primary : c.outlineStrong,
                ),
              ),
          ],
        ),
        Text(
          words[value.clamp(0, 5)],
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: value == 0 ? c.muted : c.ink,
          ),
        ),
      ],
    );
  }
}
