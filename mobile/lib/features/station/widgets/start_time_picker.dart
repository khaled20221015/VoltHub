import 'package:flutter/material.dart';

import '../../../core/booking.dart';
import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';
import '../station_formats.dart';
import 'pick_chip.dart';

// "Start time": every start time on a 15 minute mark, one row per hour. A
// time is only tappable when the whole booking fits before the next booking
// or closing time, so a time that is missing or struck through is taken.
//
//   [08:00] [08:15] [08:30] [08:45]
//   [09:00] [09:15] [09:30] [09:45]     ← for 1 h, 09:15 on is struck through
//   [11:00] [11:15] [11:30] [11:45]     ← no 10:00 row: that hour is booked
//
// An hour where nothing can start is left out. The sums live in
// core/booking.dart (ChargerAvailability.startTimes), so nothing offered here
// can overlap a booking.
//
// Used by: StationDetailsPage.
class StartTimePicker extends StatelessWidget {
  const StartTimePicker({
    super.key,
    required this.day,
    required this.bay,
    required this.minutes,
    required this.when,
    required this.selected,
    required this.onPick,
  });

  final ChargerAvailability day;
  final BayAvailability bay;

  /// How long the booking is.
  final int minutes;

  /// The day picked, inside a sentence: "today", "tomorrow", "on Wed 16".
  final String when;

  /// The start picked, in minutes past midnight, or null.
  final int? selected;

  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final starts = day.startTimes(bay, minutes).toSet();

    if (starts.isEmpty) {
      return Text(
        'No free stretch of ${durationLabel(minutes)} on ${bay.label} $when. '
        'Pick a shorter time, another bay or another day.',
        style: TextStyle(fontSize: 13, height: 1.45, color: c.muted),
      );
    }

    final hours = {for (final start in starts) start ~/ 60}.toList()..sort();

    final quartersPerRow = 60 ~/ day.slotMinutes;
    final anyStruckThrough = hours.length * quartersPerRow > starts.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final hour in hours)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (var q = 0; q < quartersPerRow; q++) ...[
                  if (q > 0) const SizedBox(width: 8),
                  Expanded(child: _chip(hour * 60 + q * day.slotMinutes, starts)),
                ],
              ],
            ),
          ),
        if (anyStruckThrough)
          Text(
            'A crossed out time has passed, or ${durationLabel(minutes)} from it would run '
            'into a booking or past closing.',
            style: TextStyle(fontSize: 12, height: 1.45, color: c.muted),
          ),
      ],
    );
  }

  Widget _chip(int start, Set<int> starts) => PickChip(
        label:  minutesToClock24(start),
        selected: start == selected,
        onTap: starts.contains(start) ? () => onPick(start) : null,
        tabular: true,
      );
}
