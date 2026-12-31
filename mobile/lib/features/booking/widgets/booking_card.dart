import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../core/booking.dart';
import '../../../core/formats.dart';
import '../../../widgets/detail_line.dart';
import '../../../widgets/keypad_code_box.dart';
import '../../rating/widgets/my_rating_line.dart';
import '../../rating/widgets/rate_button.dart';

// One booking in My bookings: when and where, what it cost, and whatever it
// can still do — show its keypad code, open the live charging screen, or be
// cancelled. A cancelled or finished one shows what was kept and what came
// back instead, and once it really charged: "Rate this station", or the
// rating the driver already gave.
//
// Used by: MyBookingsPage.
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.busy = false,
    this.isNew = false,
    this.onCancel,
    this.onOpenCharging,
    this.onRate,
  });

  final Booking booking;

  /// True while this booking is being cancelled.
  final bool busy;

  /// Booked a moment ago: a green border and "New" beside the name.
  final bool isNew;

  /// Null when the booking can no longer be cancelled: no button is shown.
  final VoidCallback? onCancel;

  /// Opens the live charging screen. Null for a booking that is over.
  final VoidCallback? onOpenCharging;

  /// Opens the rating sheet. Null unless the API says canRate: the session
  /// is over, it really charged, and the station has not been rated yet.
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cur = booking.currency;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isNew ? c.success : c.outline, width: isNew ? 1.6 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Station name
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.chargerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
                ),
              ),
              if (isNew) ...[
                const SizedBox(width: 8),
                Text(
                  'New',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.success),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),

          // Date, from – to
          Text(
            '${dateOf(booking.start)} · ${dateTimeToClock(booking.start)} – ${dateTimeToClock(booking.end)}',
            style: TextStyle(fontSize: 13, color: c.muted),
          ),

          const SizedBox(height: 10),
          Divider(height: 1, color: c.outline),
          const SizedBox(height: 8),

          // Only at a station with a keypad, and only until the booking ends:
          // the API stops sending the code after that.
          if (booking.hasAccessCode) ...[
            const SizedBox(height: 4),
            KeypadCodeBox(
              code: booking.accessCode!,
              note: '${KeypadCodeBox.howToUse}\n'
                  'It works from ${dateTimeToClock(booking.start)} to ${dateTimeToClock(booking.end)}.',
            ),
            const SizedBox(height: 10),
          ],

          // The charger came out of the car and nothing is being counted
          // until the driver answers. It goes here, above the money, because
          // it is the only thing on this card that needs them right now.
          if (booking.awaitingDecision) ...[
            _DisconnectedLine(onTap: onOpenCharging),
            const SizedBox(height: 10),
          ] else if (booking.isCharging) ...[
            Row(
              children: [
                Icon(Icons.bolt_rounded, size: 16, color: c.success),
                const SizedBox(width: 5),
                Text(
                  'Charging now',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.success),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          if (booking.batteryFull) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(Icons.battery_charging_full_rounded, size: 17, color: c.success),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Battery full — charging finished on its own.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.success),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (booking.isCancelled)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'Booking cancelled',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.danger),
              ),
            ),

          // The money. A booking cancelled before it started charged nothing,
          // so it has no Charging line: only the fee was taken.
          if (booking.chargingSpent > 0 || !booking.isCancelled)
            DetailLine(label: 'Charging', value: money(booking.chargingSpent, cur)),
          DetailLine(label: 'Booking fee', value: money(booking.bookingFee, cur)),
          DetailLine(label: 'Total', value: money(booking.totalSpent, cur), bold: true),

          if (onOpenCharging != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 42,
              child: FilledButton.icon(
                onPressed: onOpenCharging,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.electric_car_rounded, size: 19),
                label: const Text('Charging details'),
              ),
            ),
          ],

          if (booking.myRating != null) ...[
            const SizedBox(height: 10),
            MyRatingLine(rating: booking.myRating!),
          ] else if (onRate != null) ...[
            const SizedBox(height: 10),
            RateButton(label: 'Rate this station', onPressed: onRate),
          ],

          if (onCancel != null || busy) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 42,
              child: OutlinedButton(
                onPressed: busy ? null : onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.danger,
                  side: BorderSide(color: c.danger.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(busy ? 'Cancelling…' : 'Cancel booking'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Charger disconnected — tap to answer", on a card whose charger came out
/// of the car. Tapping opens the charging screen, where the question is asked
/// in full and can actually be answered.
class _DisconnectedLine extends StatelessWidget {
  const _DisconnectedLine({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
        decoration: BoxDecoration(
          color: c.dangerWash,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.danger.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.power_off_rounded, size: 17, color: c.danger),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Charger disconnected. Charging is paused — tap to answer.',
                style: TextStyle(fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w600, color: c.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
