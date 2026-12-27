import 'package:flutter/material.dart';

import '../../../../core/booking.dart';
import '../../../../core/charger.dart';
import '../../../../core/formats.dart';
import '../../../../core/owner.dart';
import '../../../../theme/app_colors.dart';
import '../../../../core/rating.dart';
import '../../../../widgets/bay_status_dot.dart';
import '../../../rating/widgets/star_row.dart';
import '../../owner_formats.dart';

class PlaceStatusCard extends StatelessWidget {
  const PlaceStatusCard({super.key, required this.place});

  final OwnerPlace place;

  // line under the card.
  String get todayLine {
    final next = place.nextBooking;

    final count = place.bookingsToday == 0 ? 'No bookings today' : 'Today: ${bookingsLabel(place.bookingsToday)}';

    if (next == null) return count;

    return '$count · next ${minutesToClock24(next.fromMinutes)} – '
        '${minutesToClock24(next.toMinutes)}, ${next.bayLabel}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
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
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: c.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  place.isHome ? Icons.home_rounded : Icons.ev_station_rounded,
                  size: 21,
                  color: c.primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink),
                    ),
                    Text(
                      '${place.isHome ? 'Home' : 'Station'} · ${place.hoursLabel}',
                      style: TextStyle(fontSize: 12.5, color: c.muted),
                    ),
                    // What drivers rated this place, once anyone has.
                    if (place.averageStars != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          StarRow(stars: place.averageStars!, size: 14),
                          const SizedBox(width: 5),
                          Text(
                            '${starsLabel(place.averageStars!)} · ${ratingsCountLabel(place.ratingCount)}',
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (place.isApproved) ...[
            for (final bay in place.bays)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(bay.label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bay.speedAndPower,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: c.muted),
                      ),
                    ),
                    const SizedBox(width: 8),
                    BayStatusDot(
                      status: bay.nowStatus ?? BayNowStatus.available,
                      busyUntilMinutes: bay.busyUntilMinutes,
                    ),
                  ],
                ),
              ),
            Divider(height: 18, color: c.outline),
            Text(
              todayLine,
              style: TextStyle(
                fontSize: 13,
                color: c.inkSoft,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ] else
            _NotBookable(place: place),
        ],
      ),
    );
  }
}

/// Why nobody can book this place yet.
class _NotBookable extends StatelessWidget {
  const _NotBookable({required this.place});

  final OwnerPlace place;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rejected = place.approval == ApprovalStatus.rejected;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: rejected ? c.dangerWash : c.primaryWash,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            rejected ? Icons.block_rounded : Icons.hourglass_top_rounded,
            size: 18,
            color: rejected ? c.danger : c.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              rejected
                  ? 'Turned down by an administrator. Drivers cannot book it.'
                  : 'Waiting for an administrator to approve it. Drivers cannot book it yet.',
              style: TextStyle(fontSize: 13, height: 1.4, color: rejected ? c.danger : c.ink),
            ),
          ),
        ],
      ),
    );
  }
}
