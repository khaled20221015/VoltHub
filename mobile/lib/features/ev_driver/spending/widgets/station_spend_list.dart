import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/formats.dart';
import '../../../../core/spending.dart';
import '../../../../theme/app_colors.dart';

// Where this month's money went: one bar per place, as long as what was spent
// there. The same shape as the Station Owner's earnings chart, read the other
// way round — that one is money coming in, this one is money going out.
//
//   Abdali Boulevard Charging Hub      3 bookings
//   ████████████████████████████    44.70 JOD
//   City Mall Charging Point           1 booking
//   ████████                         8.30 JOD
//
// Bars run sideways so long station names stay readable on a phone, and each
// one carries its amount at the tip, so there is no axis to read.
//
// Used by: SpendingPage.
class StationSpendList extends StatelessWidget {
  const StationSpendList({super.key, required this.stations, required this.currency});

  final List<StationSpend> stations;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (stations.isEmpty) {
      return Text(
        'You have not charged anywhere this month.',
        style: TextStyle(fontSize: 13.5, color: c.muted),
      );
    }

    final highest = stations.fold<double>(0, (best, place) => math.max(best, place.spent));

    return LayoutBuilder(
      builder: (context, constraints) {
        // Half the width at most goes to a bar, so the amount beside it always
        // has room whatever the numbers are.
        final room = constraints.maxWidth * 0.55;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final place in stations)
              Padding(
                padding: const EdgeInsets.only(bottom: 13),
                child: Semantics(
                  label: '${place.name}, ${money(place.spent, currency)} from '
                      '${place.sessions == 1 ? '1 booking' : '${place.sessions} bookings'}',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              place.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            place.sessions == 1 ? '1 booking' : '${place.sessions} bookings',
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (place.spent > 0) ...[
                            Container(
                              // A place that cost a little still shows a sliver.
                              width: highest == 0
                                  ? 3
                                  : math.max(3.0, room * place.spent / highest),
                              height: 16,
                              decoration: BoxDecoration(
                                color: c.chartBar,
                                borderRadius:
                                    const BorderRadius.horizontal(right: Radius.circular(4)),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                money(place.spent, currency),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: c.ink,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
