import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/formats.dart';
import '../../../../core/spending.dart';
import '../../../../theme/app_colors.dart';

// One column per day, as tall as what was spent that day.
//
//   Most spent: 14 Sep 2026, 54.50 JOD from 1 booking
//
//   54 ┤                          █
//   27 ┤        █        █     █  █     █
//    0 ┼──────────────────────────────────
//       S  S  M  T  W  T  F  S  S  M  T
//
// Tap or slide a finger across it to read any day: the other columns fade so
// the one picked stands out, and the line above says what it was. Tap it again
// to go back to the biggest day.
//
// A day with nothing spent still gets a slot, so the spacing is real time and
// a quiet week looks like a quiet week.
//
// Used by: SpendingPage.
class DailySpendChart extends StatefulWidget {
  const DailySpendChart({super.key, required this.days, required this.currency});

  /// Oldest first, no gaps.
  final List<DaySpend> days;

  final String currency;

  @override
  State<DailySpendChart> createState() => _DailySpendChartState();
}

class _DailySpendChartState extends State<DailySpendChart> {
  /// The day picked by tapping, or null to show the biggest.
  int? _picked;

  static const double _plotHeight = 150;
  static const double _topRoom = 8;
  static const double _axisWidth = 40;

  @override
  void didUpdateWidget(DailySpendChart old) {
    super.didUpdateWidget(old);

    // A different window (7 days to 30) makes the old index meaningless.
    if (old.days.length != widget.days.length) _picked = null;
  }

  int get _biggest {
    var best = 0;
    for (var i = 1; i < widget.days.length; i++) {
      if (widget.days[i].spent > widget.days[best].spent) best = i;
    }
    return best;
  }

  String get _caption {
    final day = widget.days[_picked ?? _biggest];

    final what = day.spent == 0
        ? 'nothing spent'
        : '${money(day.spent, widget.currency)} from '
            '${day.sessions == 1 ? '1 booking' : '${day.sessions} bookings'}';

    return _picked == null ? 'Most spent: ${day.label}, $what' : '${day.label}: $what';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = widget.days;

    if (days.isEmpty) {
      return Text('Nothing to show yet.', style: TextStyle(fontSize: 13.5, color: c.muted));
    }

    final highest = days.fold<double>(0, (best, day) => math.max(best, day.spent));

    if (highest == 0) {
      return Text(
        'You have not spent anything on charging yet.',
        style: TextStyle(fontSize: 13.5, color: c.muted),
      );
    }

    // A round top for the scale, so the labels beside it are whole amounts.
    final axisMax = _roundUp(highest);
    double yOf(double value) => _topRoom + (1 - value / axisMax) * _plotHeight;

    final picked = _picked ?? _biggest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _caption,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.inkSoft),
        ),
        const SizedBox(height: 12),

        LayoutBuilder(
          builder: (context, constraints) {
            final slot = (constraints.maxWidth - _axisWidth) / days.length;

            // Thin columns with a gap between neighbours, never fatter than 26.
            final columnWidth = math.min(26.0, math.max(2.0, slot - 3));

            int dayAt(Offset position) =>
                ((position.dx - _axisWidth) / slot).floor().clamp(0, days.length - 1);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => setState(() {
                final hit = dayAt(details.localPosition);
                _picked = hit == _picked ? null : hit;
              }),
              onHorizontalDragUpdate: (details) =>
                  setState(() => _picked = dayAt(details.localPosition)),
              child: SizedBox(
                height: _topRoom + _plotHeight + 22,
                child: Stack(
                  children: [
                    // The scale: nothing, half and the top.
                    for (final value in [0.0, axisMax / 2, axisMax])
                      Positioned(
                        left: 0,
                        top: yOf(value) - 7,
                        width: _axisWidth - 6,
                        child: Text(
                          _short(value),
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 10.5, color: c.muted),
                        ),
                      ),

                    // The line everything stands on.
                    Positioned(
                      left: _axisWidth - 4,
                      right: 0,
                      top: yOf(0),
                      child: Container(height: 1, color: c.outline),
                    ),

                    for (var i = 0; i < days.length; i++) ...[
                      Positioned(
                        left: _axisWidth + i * slot + (slot - columnWidth) / 2,
                        top: yOf(days[i].spent),
                        width: columnWidth,
                        // Down to the axis. A day with nothing spent has no column.
                        height: math.max(0.0, yOf(0) - yOf(days[i].spent)),
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 150),
                          opacity: i == picked ? 1 : 0.42,
                          child: Container(
                            decoration: BoxDecoration(
                              color: c.chartBar,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ),
                      ),

                      // The weekday letter under every column, as long as the
                      // columns are far enough apart for the letters to read.
                      if (slot >= 16)
                        Positioned(
                          left: _axisWidth + i * slot,
                          top: yOf(0) + 5,
                          width: slot,
                          child: Text(
                            days[i].initial,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: i == picked ? FontWeight.w700 : FontWeight.w400,
                              color: i == picked ? c.ink : c.muted,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// 54.50 becomes 60, 7.2 becomes 8: a round number to put the top of the
  /// scale on, so the two labels beside it are easy to read.
  static double _roundUp(double value) {
    if (value <= 10) return value.ceilToDouble();

    final step = value <= 100 ? 10.0 : (value <= 1000 ? 50.0 : 500.0);

    return (value / step).ceil() * step;
  }

  /// "0", "30", "60" — no decimals on the scale, they only add noise.
  static String _short(double value) => value.round().toString();
}
