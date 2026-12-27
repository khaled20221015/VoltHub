import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// One tappable choice in a row of them: a day, a length or a start time.
// Filled with the brand colour when it is the one picked, greyed out and
// struck through when it cannot be picked.
//
// Used by: DayPicker, DurationPicker and StartTimePicker.
class PickChip extends StatelessWidget {
  const PickChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.tabular = false,
  });

  final String label;

  /// True for the one currently picked.
  final bool selected;

  /// Null when this choice cannot be picked: the chip is greyed out.
  final VoidCallback? onTap;

  /// Digits of equal width, so a column of clock times lines up.
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final disabled = onTap == null && !selected;

    return Material(
      color: selected
          ? c.primary
          : disabled
              ? c.surfaceMuted
              : c.surface,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? c.primary : c.outline),
          ),
          // widthFactor 1: as wide as the label in a row of chips, but still
          // centred when a grid hands the chip a fixed width.
          child: Align(
            widthFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? c.onPrimary
                    : disabled
                        ? c.muted.withValues(alpha: 0.55)
                        : c.ink,
                decoration: disabled ? TextDecoration.lineThrough : null,
                decorationColor: c.muted.withValues(alpha: 0.55),
                fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
