import 'package:flutter/material.dart';

import '../../../core/charger.dart';
import '../../../theme/app_colors.dart';
import 'directions_button.dart';

// The top of the station page: what the place is, when it is open, where it
// is and who runs it, with a button that opens the way there in Google Maps.
// Read straight off the Charger the map already has, so it
// shows at once, before anything is loaded and before sign in.
//
// Signed out, it also lists the bays with their speed and price, because the
// live bay cards further down need a sign in.
//
// Used by: StationDetailsPage.
class StationInfoCard extends StatelessWidget {
  const StationInfoCard({super.key, required this.charger, this.showBays = false});

  final Charger charger;

  /// True when the page cannot show its live bay cards (signed out).
  final bool showBays;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final facts = <(String, String)>[
      ('Hours', charger.hoursLabel),
      if (charger.address?.isNotEmpty == true) ('Address', charger.address!),
      if (charger.distanceKm != null) ('Distance', charger.distanceLabel),
      if (charger.ownerName.isNotEmpty) ('Owner', charger.ownerName),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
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
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: c.primary.withValues(alpha: 0.14),
                ),
                child: Icon(
                  charger.isHome ? Icons.home_rounded : Icons.ev_station_rounded,
                  size: 26,
                  color: c.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      charger.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${charger.isHome ? 'Home charger' : 'Charging station'} · ${charger.bayCountLabel}',
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          for (final (label, value) in facts)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.outline))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 80,
                    child: Text(label, style: TextStyle(fontSize: 13, color: c.muted)),
                  ),
                  Expanded(
                    child: Text(
                      value,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.ink),
                    ),
                  ),
                ],
              ),
            ),

          if (charger.hasLocation)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
              child: DirectionsButton(charger: charger),
            ),

          if (showBays)
            for (final bay in charger.bays)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: c.outline))),
                child: Row(
                  children: [
                    Icon(
                      bay.isFast ? Icons.bolt_rounded : Icons.access_time_rounded,
                      size: 17,
                      color: bay.isFast ? c.primary : c.inkSoft,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${bay.label} · ${bay.speedLabel} · ${bay.powerLabel}',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.ink),
                      ),
                    ),
                    Text(bay.priceLabel, style: TextStyle(fontSize: 13, color: c.muted)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
