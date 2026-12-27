
import 'package:flutter/material.dart';

import '../../../core/charging.dart';
import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/detail_line.dart';

// What the screen shows once the session is over, however it ended: the driver
// pressed End charging, answered "no" after the cable came out, cancelled the
// booking, or the slot simply ran out.

//   ✅ Session ended
//   You charged 1.284 kWh in 10m 24s.
//   ────────────────────────────────
//   Charged for        11 min of 60
//   Charging           0.82 JOD
//   Booking fee        0.50 JOD
//   Total paid         1.32 JOD
//   Back to wallet     3.68 JOD
//   Wallet balance     8.68 JOD

class SessionReceipt extends StatelessWidget {
  const SessionReceipt({super.key, required this.session});

  final ChargingSession session;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cur = session.currency;

    final ended = session.wasEndedByDriver;
    final cancelled = session.cancelledAt != null;

    final title = cancelled
        ? 'Booking cancelled'
        : session.batteryFull
            ? 'Battery full'
            : ended
                ? 'Session ended'
                : 'Session finished';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                cancelled
                    ? Icons.cancel_outlined
                    : session.batteryFull
                        ? Icons.battery_charging_full_rounded
                        : Icons.check_circle_rounded,
                size: 22,
                color: cancelled ? c.danger : c.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Text(
            session.batteryFull
                ? 'Your car took ${session.energyLabel} in ${session.chargingTimeLabel} and is now full, '
                    'so the session stopped by itself.'
                : session.chargedSeconds == 0
                    ? 'Nothing was charged, so you only paid the booking fee.'
                    : 'You charged ${session.energyLabel} in ${session.chargingTimeLabel}.',
            style: TextStyle(fontSize: 13.5, height: 1.45, color: c.inkSoft),
          ),

          const SizedBox(height: 12),
          Divider(height: 1, color: c.outline),
          const SizedBox(height: 10),

          DetailLine(
            label: 'Charged for',
            value: '${session.usedMinutes} min of ${session.durationBookingMinutes}',
          ),
          DetailLine(label: 'Energy', value: session.energyLabel),
          DetailLine(label: 'Charging', value: money(session.usedCost, cur)),
          DetailLine(label: 'Booking fee', value: money(session.bookingFee, cur)),
          DetailLine(label: 'Total paid', value: money(session.totalPaid, cur), bold: true),

          if (session.refundAmount > 0) ...[
            const SizedBox(height: 6),
            DetailLine(
              label: 'Back to your wallet',
              value: money(session.refundAmount, cur),
              tone: c.success,
              bold: true,
            ),
          ],

          if (session.walletBalanceAfter != null)
            DetailLine(
              label: 'Wallet balance',
              value: money(session.walletBalanceAfter!, cur),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              session.refundAmount > 0
                  ? 'You paid only for the minutes that really charged your car. '
                      'The rest came back; the booking fee never does.'
                  : 'The whole slot charged your car, so there was nothing to give back.',
              style: TextStyle(fontSize: 12.5, height: 1.45, color: c.muted),
            ),
          ),
        ],
      ),
    );
  }
}
