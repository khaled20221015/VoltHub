import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// One of the "3 / 5 / 10" buttons under the amount field. Tapping it fills
// the amount in; it is outlined in the brand colour while that amount is
// the one in the field.
//
// Used by: TopUpForm.
class QuickAmountChip extends StatelessWidget {
  const QuickAmountChip({
    super.key,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  /// In JOD.
  final int amount;

  /// True when the amount field holds exactly this amount.
  final bool selected;

  /// Null while the form is sending, which greys the button out.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: selected ? c.primaryWash : c.surface,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? c.primary : c.outline,
              width: selected ? 1.6 : 1.2,
            ),
          ),
          child: Text(
            '$amount',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: selected ? c.primary : c.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}
