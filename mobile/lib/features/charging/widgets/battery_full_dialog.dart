
import 'package:flutter/material.dart';

import '../../../core/charging.dart';
import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/detail_line.dart';


//   🔋 Battery full
//   Your car is fully charged, so the session has ended by itself.
//   The bay has been switched off.
//   Charged     0.917 kWh in 5m 00s
//   You paid    0.78 JOD
//   Back to you 8.57 JOD
//   [ Done ]



// Used by: ChargingDetailsPage.
class BatteryFullDialog extends StatelessWidget {
  const BatteryFullDialog({super.key, required this.session});

  final ChargingSession session;

  static Future<void> show(BuildContext context, ChargingSession session) => showDialog<void>(
        context: context,
        builder: (context) => BatteryFullDialog(session: session),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cur = session.currency;

    return AlertDialog(
      icon: Icon(Icons.battery_charging_full_rounded, color: c.success, size: 32),
      title: const Text('Battery full'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your car is fully charged, so the session has ended by itself and '
            'the bay has been switched off.',
            style: TextStyle(fontSize: 14, height: 1.45, color: c.inkSoft),
          ),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.outline),
            ),
            child: Column(
              children: [
                DetailLine(
                  label: 'Charged',
                  value: '${session.energyLabel} in ${session.chargingTimeLabel}',
                ),
                DetailLine(label: 'You paid', value: money(session.usedCost, cur)),
                if (session.refundAmount > 0)
                  DetailLine(
                    label: 'Back to your wallet',
                    value: money(session.refundAmount, cur),
                    tone: c.success,
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
