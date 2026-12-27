import 'package:flutter/material.dart';

import '../../../core/formats.dart';
import '../../../core/rating.dart';
import '../../../theme/app_colors.dart';
import 'star_row.dart';

// One rating in a list:
//
//   Omar                         ★★★★☆
//   “Fast charging and easy to find.”
//   14 Dec 2026
//
// On the station page the first line is the driver's first name; on a
// driver's profile it is the station, since that is who wrote it.
//
// Used by: RatingsPanel, and the "See all" sheet it opens.
class RatingTile extends StatelessWidget {
  const RatingTile({super.key, required this.rating, this.showStation = false});

  final Rating rating;

  /// True on the driver's profile: show the station instead of the writer.
  final bool showStation;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final who = showStation ? rating.chargerName : rating.authorName;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  who.isEmpty ? 'VoltHub user' : who,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink),
                ),
              ),
              StarRow(stars: rating.stars.toDouble(), size: 15),
            ],
          ),
          if (rating.hasComment) ...[
            const SizedBox(height: 3),
            Text(
              '“${rating.comment!.trim()}”',
              style: TextStyle(fontSize: 13, height: 1.4, color: c.inkSoft),
            ),
          ],
          if (rating.createdAt != null) ...[
            const SizedBox(height: 3),
            Text(dateOf(rating.createdAt!), style: TextStyle(fontSize: 11.5, color: c.muted)),
          ],
        ],
      ),
    );
  }
}
