import 'package:flutter/material.dart';

import '../../../core/booking.dart';
import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/keypad_code_box.dart';
import '../../booking/my_bookings_page.dart';
import '../station_formats.dart';

// Right after booking a bay that has a keypad: the booking is confirmed, and
// this is the code to type at the station. It takes the place of the usual
// "Booking confirmed" SnackBar, because a code that is gone after six seconds
// is no use to anyone.
//
//   ✓ Booking confirmed
//   Arduino Demo · Bay 1
//   Sat 19 Sep 2026 · 16:00 – 17:00
//
//   KEYPAD CODE
//   [4] [8] [2] [9] [1] [3]
//   Type it on the station keypad, then press #.
//   It switches on Bay 1 only, from 16:00 to 17:00.
//
//   [ My bookings ]  [ Done ]
//
// The same code stays on the booking in My bookings until the booking ends.
//
// Used by: StationDetailsPage.
class BookingCodeSheet extends StatelessWidget {
  const BookingCodeSheet({super.key, required this.booking});

  /// The booking the API just confirmed. Its accessCode is not null.
  final Booking booking;

  /// Opens the sheet over [context] and waits until it is closed.
  static Future<void> show(BuildContext context, {required Booking booking}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => BookingCodeSheet(booking: booking),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final from = dateTimeToClock(booking.start);
    final to = dateTimeToClock(booking.end);

    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + MediaQuery.viewPaddingOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: c.outlineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Icon(Icons.check_circle_rounded, color: c.success, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Booking confirmed', style: Theme.of(context).textTheme.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${booking.chargerName} · ${booking.bayLabel}',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink),
            ),
            const SizedBox(height: 2),
            Text(
              '${fullDate(booking.start)} · $from – $to',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
            const SizedBox(height: 18),

            KeypadCodeBox(
              code: booking.accessCode ?? '',
              large: true,
              note: '${KeypadCodeBox.howToUse}\n'
                  'It switches on ${booking.bayLabel} only, from $from to $to.',
            ),
            const SizedBox(height: 10),
            Text(
              'You can find this code again in My bookings.',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () {
                        final navigator = Navigator.of(context);
                        navigator.pop();
                        navigator.push(
                          MaterialPageRoute<void>(builder: (_) => const MyBookingsPage()),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.ink,
                        side: BorderSide(color: c.outlineStrong),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('My bookings'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: c.onPrimary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
