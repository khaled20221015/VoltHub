
import 'package:flutter/material.dart';

import '../../../core/charging.dart';
import '../../../core/formats.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/detail_line.dart';

// What the driver sees the moment the charger is pulled out of the car.
//   Charger disconnected
//   The charger was unplugged from your car. Charging is paused.
//   Nothing is being charged while it is out.
//   [ End session ]   [ Keep charging ]

class DisconnectedDialog extends StatelessWidget {
  const DisconnectedDialog({super.key, required this.session});

  final ChargingSession session;

  static Future<bool?> show(BuildContext context, ChargingSession session) => showDialog<bool>(
        context: context,
        barrierDismissible: false, // Closing the window by clicking outside of it is prevented.
        builder: (context) => DisconnectedDialog(session: session),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cur = session.currency;

    return AlertDialog(
      icon: Icon(Icons.power_off_rounded, color: c.danger, size: 30),
      title: const Text('Charger disconnected'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The charger was unplugged from your car, so charging is paused. '
            'You are not being charged for this time.',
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
                DetailLine(label: 'Charged so far', value: session.energyLabel),
                DetailLine(label: 'Cost so far', value: money(session.spent, cur)),
                DetailLine(
                  label: 'Back if you end now',
                  value: money(session.refundIfEndedNow, cur),
                  tone: c.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Text(
            'Do you want to carry on with the session?',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.ink),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: c.danger),
          child: const Text('End session'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Keep charging'),
        ),
      ],
    );
  }
}
