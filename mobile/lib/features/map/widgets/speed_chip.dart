import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../core/charger.dart';

// Slow or Fast, as two chips. The picked one is outlined and washed in the
// brand colour, because the two are priced apart and the owner has to see
// which one they are pricing.
//
// Used by: BayCard.
class SpeedChip extends StatelessWidget {
  const SpeedChip({
    super.key,
    required this.speed,
    required this.selected,
    required this.onTap,
  });

  final ChargingSpeed speed;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isFast = speed == ChargingSpeed.fast;

    return Material(
      color: selected ? c.primaryWash : c.surface,
      borderRadius: BorderRadius.circular(11),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? c.primary : c.outline,
              width: selected ? 1.6 : 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isFast ? Icons.bolt_rounded : Icons.access_time_rounded,
                size: 17,
                color: selected ? c.primary : c.muted,
              ),
              const SizedBox(width: 6),
              Text(
                isFast ? 'Fast' : 'Slow',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? c.primary : c.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
