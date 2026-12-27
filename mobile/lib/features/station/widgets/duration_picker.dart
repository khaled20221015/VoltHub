import 'package:flutter/material.dart';

import '../station_formats.dart';
import 'pick_chip.dart';

// "How long": 15 min, 30 min, 45 min, 1 h, 1 h 30 min, 2 h, 3 h, 4 h, or
// whatever the API's rules allow. A length that fits nowhere on the picked bay
// that day is struck through, so the driver sees it before picking a start.
//
// Used by: StationDetailsPage.
class DurationPicker extends StatelessWidget {
  const DurationPicker({
    super.key,
    required this.choices,
    required this.selected,
    required this.fitsSomewhere,
    required this.onPick,
  });

  /// In minutes, shortest first.
  final List<int> choices;

  final int selected;

  /// True when a booking of that many minutes has at least one start time.
  final bool Function(int minutes) fitsSomewhere;

  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final minutes in choices)
          PickChip(
            label: durationLabel(minutes),
            selected: minutes == selected,
            onTap: fitsSomewhere(minutes) ? () => onPick(minutes) : null,
          ),
      ],
    );
  }
}
