import 'package:flutter/material.dart';

import '../../../../core/formats.dart';
import '../../../../core/rating.dart';
import '../../../../theme/app_colors.dart';
import '../../../../widgets/detail_line.dart';
import '../../../rating/widgets/my_rating_line.dart';
import '../../../rating/widgets/rate_button.dart';
import '../../../rating/widgets/star_row.dart';

// One finished charging session at the owner's place:
//
//   Omar Haddad                     ★★★★☆ 4.2 (12)
//   Abdali Boulevard Charging Hub · Bay 2
//   14 Dec 2026 · 10:00 – 11:00
//   ───────────────────────────────────────────
//   Charged for                          45 min
//   You earned                         3.30 JOD
//   [ ☆ Rate the driver ]      or     Your rating ★★☆☆☆ “…”
//
// The stars next to the name are what owners rated this driver so far, so
// the owner knows who is coming back to their station.
//
// Used by: RateDriversPage.
class OwnerSessionCard extends StatelessWidget {
  const OwnerSessionCard({super.key, required this.session, this.onRate});

  final OwnerSession session;

  /// Null once the driver is rated: the card shows the rating instead.
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  session.driverName.isEmpty ? 'Driver' : session.driverName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
                ),
              ),
              const SizedBox(width: 8),
              if (session.driverAverage != null) ...[
                StarRow(stars: session.driverAverage!, size: 14),
                const SizedBox(width: 4),
                Text(
                  '${starsLabel(session.driverAverage!)} (${session.driverRatingCount})',
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
              ] else
                Text('New driver', style: TextStyle(fontSize: 12, color: c.muted)),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${session.chargerName} · ${session.bayLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: c.inkSoft),
          ),
          Text(
            '${dateOf(session.start)} · ${dateTimeToClock(session.start)} – ${dateTimeToClock(session.end)}',
            style: TextStyle(fontSize: 13, color: c.muted),
          ),

          const SizedBox(height: 10),
          Divider(height: 1, color: c.outline),
          const SizedBox(height: 8),

          DetailLine(label: 'Charged for', value: '${session.usedMinutes} min'),
          DetailLine(label: 'You earned', value: money(session.earned, session.currency), bold: true),

          if (session.myRating != null) ...[
            const SizedBox(height: 10),
            MyRatingLine(rating: session.myRating!, label: 'You rated the driver'),
          ] else if (onRate != null) ...[
            const SizedBox(height: 10),
            RateButton(label: 'Rate the driver', onPressed: onRate),
          ],
        ],
      ),
    );
  }
}
