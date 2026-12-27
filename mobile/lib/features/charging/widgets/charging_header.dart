
import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../core/charging.dart';

// Used by: ChargingDetailsPage.
class ChargingHeader extends StatelessWidget {
  const ChargingHeader({super.key, required this.session});

  final ChargingSession session;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            session.chargerName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
          ),
          const SizedBox(height: 3),
          Text(
            '${session.bayLabel} · ${session.bookingTimeLabel} · ${session.powerLabel}',
            style: TextStyle(fontSize: 13, color: c.muted),
          ),
        ],
      ),
    );
  }
}
