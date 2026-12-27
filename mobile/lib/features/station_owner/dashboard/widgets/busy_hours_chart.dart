import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/formats.dart';
import '../../../../theme/app_colors.dart';

// Busy hours: one column for each hour of the day, as tall as the number of
// bays that were in use at that hour on an average day this month.
//
//   Busiest: 09:00 – 10:00, 1.8 of 11 bays in use on average
//
//   2 ┤              ▆                 ▆
//   1 ┤            ▅ ▇ ▆ ▅ ▅ ▆ ▆ ▅ ▆ ▇ ▆ ▆ ▆ ▆ ▆ ▅
//   0 ┼──────────────────────────────────────────────
//      00          06          12          18
//
// Tap or slide a finger across the chart to read any hour: the other columns
// fade so the one picked stands out. Tap it again to go back to the busiest.
//
// Used by: DashboardPage.
class BusyHoursChart extends StatefulWidget {
  const BusyHoursChart({super.key, required this.busyHours, required this.totalBays});

  /// 24 values, hour 00 to hour 23: average bays in use.
  final List<double> busyHours;

  /// Bays at all the owner's approved places.
  final int totalBays;

  @override
  State<BusyHoursChart> createState() => _BusyHoursChartState();
}

class _BusyHoursChartState extends State<BusyHoursChart> {
  /// The hour picked by tapping, or null to show the busiest.
  int? _picked;

  static const double _plotHeight = 140;
  static const double _topRoom = 8;
  static const double _axisWidth = 24;

  int get _busiest {
    var best = 0;
    for (var hour = 1; hour < widget.busyHours.length; hour++) {
      if (widget.busyHours[hour] > widget.busyHours[best]) best = hour;
    }
    return best;
  }

  static String _two(int number) => number.toString().padLeft(2, '0');

  /// "09:00 – 10:00", and "23:00 – 24:00" for the last hour.
  static String _hourRange(int hour) => '${minutesToClock24(hour * 60)} – ${minutesToClock24((hour + 1) * 60)}';

  String get _caption {
    final hour = _picked ?? _busiest;
    final value = widget.busyHours[hour].toStringAsFixed(1);
    final bays = '$value of ${widget.totalBays} bays in use on average';

    return _picked == null ? 'Busiest: ${_hourRange(hour)}, $bays' : '${_hourRange(hour)}: $bays';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hours = widget.busyHours;
    final highest = hours.fold<double>(0, math.max);

    if (highest == 0) {
      return Text(
        'No bookings have gone by yet this month.',
        style: TextStyle(fontSize: 13.5, color: c.muted),
      );
    }

    // A round top for the scale: 1.8 bays gives a chart that goes up to 2.
    final axisMax = math.max(1.0, highest.ceilToDouble());
    double yOf(double value) => _topRoom + (1 - value / axisMax) * _plotHeight;

    return LayoutBuilder(
      builder: (context, constraints) {
        final slot = (constraints.maxWidth - _axisWidth) / 24;

        // Thin columns with a gap between neighbours, never wider than 24.
        final columnWidth = math.min(24.0, math.max(2.0, slot - 2));

        int hourAt(Offset position) => ((position.dx - _axisWidth) / slot).floor().clamp(0, 23);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _caption,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 12),

            Semantics(
              label: 'Busy hours chart. ${_caption.replaceAll('–', 'to')}.',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  final hour = hourAt(details.localPosition);
                  setState(() => _picked = _picked == hour ? null : hour);
                },
                onHorizontalDragUpdate: (details) => setState(() => _picked = hourAt(details.localPosition)),
                child: SizedBox(
                  height: _topRoom + _plotHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Three quiet guide lines, with their numbers on the left.
                      for (final tick in [0.0, axisMax / 2, axisMax]) ...[
                        Positioned(
                          left: _axisWidth,
                          right: 0,
                          top: yOf(tick) - (tick == 0 ? 1 : 0.5),
                          child: Container(height: 1, color: tick == 0 ? c.outlineStrong : c.outline),
                        ),
                        Positioned(
                          left: 0,
                          width: _axisWidth - 6,
                          top: yOf(tick) - 7,
                          child: Text(
                            tick % 1 == 0 ? tick.toStringAsFixed(0) : tick.toStringAsFixed(1),
                            textAlign: TextAlign.right,
                            style: TextStyle(fontSize: 10.5, height: 1.2, color: c.muted),
                          ),
                        ),
                      ],

                      // One column per hour, standing on the bottom line.
                      Positioned(
                        left: _axisWidth,
                        right: 0,
                        top: _topRoom,
                        height: _plotHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var hour = 0; hour < 24; hour++)
                              SizedBox(
                                width: slot,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    key: ValueKey('hour-$hour'),
                                    width: columnWidth,
                                    height: hours[hour] / axisMax * _plotHeight,
                                    decoration: BoxDecoration(
                                      color: _picked == null || _picked == hour
                                          ? c.chartBar
                                          : c.chartBar.withValues(alpha: 0.35),
                                      // Square on the bottom line, rounded at the top.
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),

            // The hour under the columns, every six hours.
            SizedBox(
              height: 16,
              child: Stack(
                children: [
                  for (final hour in [0, 6, 12, 18])
                    Positioned(
                      left: _axisWidth + slot * hour,
                      child: Text(_two(hour), style: TextStyle(fontSize: 10.5, color: c.muted)),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
