import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// Five stars, read only: ★★★★☆ for 4, ★★★★⯪ for 4.5 (a half star from .25 up
// to .75, a full one above that).
//
// Used by: RatingTile, MyRatingLine, RatingsPanel, PlaceStatusCard, OwnerSessionCard.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 16});

  /// 0 to 5, halves allowed.
  final double stars;

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            stars >= i - 0.25
                ? Icons.star_rounded
                : stars >= i - 0.75
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
            size: size,
            color: stars >= i - 0.75 ? c.primary : c.outlineStrong,
          ),
      ],
    );
  }
}
