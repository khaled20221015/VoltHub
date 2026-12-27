import 'package:flutter/material.dart';

import '../station_formats.dart';
import 'pick_chip.dart';

// The row of days to book on: Today, Tomorrow, then "Wed 16", up to the last
// day the API allows. Counted from the station's clock, not the phone's.
//
// Used by: StationDetailsPage.
class DayPicker extends StatelessWidget {
  const DayPicker({
    super.key,
    required this.today,
    required this.daysAhead,
    required this.selected,
    required this.onPick,
  });

  /// Midnight today, on the station's clock.
  final DateTime today;

  /// How many days after today can be booked: 7 gives 8 chips.
  final int daysAhead;

  /// The day picked, as days after today.
  final int selected;

  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: daysAhead + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, offset) => PickChip(
          label: dayChipLabel(today, offset),
          selected: offset == selected,
          onTap: () => onPick(offset),
        ),
      ),
    );
  }
}
