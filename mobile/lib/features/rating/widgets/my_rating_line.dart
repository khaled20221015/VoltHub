import 'package:flutter/material.dart';

import '../../../core/rating.dart';
import '../../../theme/app_colors.dart';
import 'star_row.dart';

// The rating you already gave, on a card that can no longer be rated:
//
//   Your rating  ★★★★☆
//   “Fast charging and easy to find.”
//
// Used by: BookingCard, ChargingDetailsPage (under the receipt), OwnerSessionCard.
class MyRatingLine extends StatelessWidget {
  const MyRatingLine({super.key, required this.rating, this.label = 'Your rating'});

  final Rating rating;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A Wrap, not a Row: on a narrow phone the stars drop under the label
          // instead of running off the card.
          Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.inkSoft)),
              StarRow(stars: rating.stars.toDouble(), size: 16),
            ],
          ),
          if (rating.hasComment) ...[
            const SizedBox(height: 4),
            Text(
              '“${rating.comment!.trim()}”',
              style: TextStyle(fontSize: 12.5, height: 1.4, fontStyle: FontStyle.italic, color: c.muted),
            ),
          ],
        ],
      ),
    );
  }
}
