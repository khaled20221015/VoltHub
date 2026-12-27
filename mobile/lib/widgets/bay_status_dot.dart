
import 'package:flutter/material.dart';

import '../core/booking.dart';
import '../core/formats.dart';
import '../theme/app_colors.dart';


//   ● Available now      ● In use until 14:30      ● Closed now      ● Out of service

class BayStatusDot extends StatelessWidget {
  const BayStatusDot({super.key, required this.status, this.busyUntilMinutes});

  final BayNowStatus status;


  final int? busyUntilMinutes;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final (colour, label) = switch (status) {
      BayNowStatus.available => (c.success, 'Available now'),
      BayNowStatus.inUse => (
          c.primary,
          busyUntilMinutes == null
              ? 'In use now'
              : 'In use until ${minutesToClock24(busyUntilMinutes!)}',
        ),
      BayNowStatus.closed => (c.muted, 'Closed now'),
      BayNowStatus.offline => (c.danger, 'Out of service'),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: colour),
        ),
      ],
    );
  }
}
