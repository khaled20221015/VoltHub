import 'package:flutter/material.dart';

import '../../../core/booking.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/bay_status_dot.dart';

// One charging bay on the station page: its name, speed and price, what it is
// doing right now, and from when to when it is free on the day picked.
//
//   ┌───────────────────────────────────────────────┐
//   │ ⚡ Bay 2 · Fast · 60 kW          1.20 JOD/kWh │
//   │ ● In use until 11:00                          │
//   │ Free today: 11:00 – 24:00                     │
//   └───────────────────────────────────────────────┘
//
// A bay with nothing free that day is faded, says why, and cannot be tapped.
//
// Used by: StationDetailsPage, once for every bay.
class BayCard extends StatelessWidget {
  const BayCard({
    super.key,
    required this.bay,
    required this.currency,
    required this.when,
    required this.selected,
    required this.onTap,
  });

  final BayAvailability bay;
  final String currency;

  /// The day picked, inside a sentence: "today", "tomorrow", "on Wed 16".
  final String when;

  final bool selected;

  /// Null when the bay cannot be booked that day.
  final VoidCallback? onTap;

  /// "Free today: 08:00 – 10:00 · 11:00 – 24:00", or why nothing is free.
  String get freeLine {
    if (bay.isOffline) return 'Out of service, so it cannot be booked';

    if (!bay.isBookable) {
      return bay.booked.isEmpty ? 'No time left to book $when' : 'Fully booked $when';
    }

    // Three windows fit on a phone; say how many more there are.
    final shown = bay.free.take(3).map((window) => window.label).join('  ·  ');
    final more = bay.free.length - 3;

    return 'Free $when: $shown${more > 0 ? '  +$more more' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = bay.isFast ? c.primary : c.inkSoft;

    return Opacity(
      opacity: bay.isBookable ? 1 : 0.7,
      child: Material(
        color: selected ? c.primaryWash : c.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? c.primary : c.outline,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      bay.isFast ? Icons.bolt_rounded : Icons.access_time_rounded,
                      size: 20,
                      color: accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${bay.label} · ${bay.speedLabel} · ${bay.powerLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${bay.pricePerKWh.toStringAsFixed(2)} $currency/kWh',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: accent),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.check_circle_rounded, size: 20, color: c.primary),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                BayStatusDot(status: bay.nowStatus, busyUntilMinutes: bay.busyUntilMinutes),
                const SizedBox(height: 5),
                Text(
                  freeLine,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: bay.isBookable ? c.inkSoft : c.muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
