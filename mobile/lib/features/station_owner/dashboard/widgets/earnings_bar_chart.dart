import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/owner.dart';
import '../../../../theme/app_colors.dart';
import '../../owner_formats.dart';

// A horizontal bar chart: one bar per station or home, as long as what it
// earned this month.
//
//   [⚡] Abdali Boulevard Charging Hub      50 bookings
//   ██████████████████████████████████    418.40 JOD
//   [⚡] City Mall Charging Point           48 bookings
//   ████████████████████████████████      377.05 JOD
//   [⌂] Dabouq Home Charger                21 bookings
//   ███                                    33.60 JOD
//
// Bars run sideways so long place names stay readable on a phone. Every bar
// carries its value at its tip, so there is no axis to read. The longest bar
// is sized so its value still fits beside it: nothing is ever cut off.
// Bars are drawn in the order given; the API sends the highest first.
//
// Used by: DashboardPage.
class EarningsBarChart extends StatelessWidget {
  const EarningsBarChart({super.key, required this.places, required this.currency});

  final List<PlaceEarnings> places;
  final String currency;

  /// How thick a bar is. Thin on purpose: the length is what carries the number.
  static const double barThickness = 18;

  String _value(PlaceEarnings place) => '${amount(place.earnings)} $currency';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (places.isEmpty) {
      return Text('No approved stations or homes yet.', style: TextStyle(fontSize: 13.5, color: c.muted));
    }

    // Merged with the inherited text style, so what is measured below is
    // exactly what is drawn (the theme adds letter spacing, for one).
    final valueStyle = DefaultTextStyle.of(context).style.merge(TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: c.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    ));

    final highest = places.map((place) => place.earnings).fold<double>(0, math.max);

    return LayoutBuilder(
      builder: (context, constraints) {
        // The widest value label decides how long the longest bar may be.
        final widestValue = places
            .map((place) => _textWidth(context, _value(place), valueStyle))
            .fold<double>(0, math.max);

        final room = math.max(0.0, constraints.maxWidth - widestValue - 10);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final place in places)
              Semantics(
                label: '${place.name}, ${place.isHome ? 'home' : 'station'}, earned ${_value(place)} '
                    'from ${bookingsLabel(place.bookings)}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            place.isHome ? Icons.home_rounded : Icons.ev_station_rounded,
                            size: 16,
                            color: c.muted,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              place.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(bookingsLabel(place.bookings), style: TextStyle(fontSize: 12, color: c.muted)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (place.earnings > 0) ...[
                            Container(
                              key: ValueKey('bar-${place.chargerId}'),
                              // A place that earned a little still shows a sliver.
                              width: math.max(3.0, room * place.earnings / highest),
                              height: barThickness,
                              decoration: BoxDecoration(
                                color: c.chartBar,
                                // Square where the bar starts, rounded at the tip.
                                borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Text(_value(place), style: valueStyle),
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

  static double _textWidth(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();

    return painter.width;
  }
}
