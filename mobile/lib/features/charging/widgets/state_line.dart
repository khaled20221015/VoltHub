
import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../core/charging.dart';

// The one line under the battery that says what is happening: charging,
// paused because the cable is out, waiting for the keypad code, or over.


// Used by: ChargingDetailsPage.
class StateLine extends StatelessWidget {
  const StateLine({super.key, required this.session});

  final ChargingSession session;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final (Color tone, IconData icon) = session.awaitingDecision
        ? (c.danger, Icons.power_off_rounded)
        : session.isCharging
            ? (c.success, Icons.bolt_rounded)
            : session.isFinished
                ? (c.muted, Icons.check_circle_outline_rounded)
                : (c.primary, Icons.pause_circle_outline_rounded);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: tone),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            session.messageUnderBattery,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: tone),
          ),
        ),
      ],
    );
  }
}
