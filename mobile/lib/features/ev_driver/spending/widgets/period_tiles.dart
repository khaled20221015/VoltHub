import 'package:flutter/material.dart';

import '../../../../core/formats.dart';
import '../../../../core/spending.dart';
import '../../../../theme/app_colors.dart';

// The three numbers the screen exists to give, side by side at the top:
//
//   ┌──────────┬──────────┬──────────┐
//   │ TODAY    │ THIS WEEK│ THIS MONTH│
//   │ 9.85     │ 54.50    │ 120.35   │
//   │ JOD      │ JOD      │ JOD      │
//   └──────────┴──────────┴──────────┘
//
// Tapping one switches the chart under it to that stretch of days, and the
// picked tile is outlined so it is clear which one the chart is showing.
//
// Used by: SpendingPage.
enum SpendPeriod { today, week, month }

class PeriodTiles extends StatelessWidget {
  const PeriodTiles({
    super.key,
    required this.spending,
    required this.picked,
    required this.onPick,
  });

  final DriverSpending spending;
  final SpendPeriod picked;
  final ValueChanged<SpendPeriod> onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Tile(
            label: 'TODAY',
            value: spending.today,
            currency: spending.currency,
            picked: picked == SpendPeriod.today,
            onTap: () => onPick(SpendPeriod.today),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _Tile(
            label: 'THIS WEEK',
            value: spending.thisWeek,
            currency: spending.currency,
            picked: picked == SpendPeriod.week,
            onTap: () => onPick(SpendPeriod.week),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _Tile(
            label: 'THIS MONTH',
            value: spending.thisMonth,
            currency: spending.currency,
            picked: picked == SpendPeriod.month,
            onTap: () => onPick(SpendPeriod.month),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.currency,
    required this.picked,
    required this.onTap,
  });

  final String label;
  final double value;
  final String currency;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      button: true,
      selected: picked,
      label: '$label, ${money(value, currency)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 11, 11, 12),
          decoration: BoxDecoration(
            color: picked ? c.primaryWash : c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: picked ? c.primary.withValues(alpha: 0.55) : c.outline,
              width: picked ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: picked ? c.primary : c.muted,
                ),
              ),
              const SizedBox(height: 7),

              // Shrinks rather than wrapping, so three tiles fit any phone.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value.toStringAsFixed(2),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(currency, style: TextStyle(fontSize: 11, color: c.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
