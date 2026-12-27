import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// The "Rate this station" / "Rate the driver" button, the same on every card.
//
// Used by: BookingCard, ChargingDetailsPage (under the receipt), OwnerSessionCard.
class RateButton extends StatelessWidget {
  const RateButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      height: 42,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          side: BorderSide(color: c.primary.withValues(alpha: 0.55)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        icon: const Icon(Icons.star_outline_rounded, size: 20),
        label: Text(label),
      ),
    );
  }
}
