import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// The bar fixed to the bottom of the station page: what is picked so far, and
// the button that opens the summary. It stays in reach however far down the
// start times go.
//
//   Bay 2 · Today                           ┌──────────┐
//   10:00 – 11:00 · 1 h                     │ Review → │
//                                           └──────────┘
//
// Used by: StationDetailsPage.
class BookingBar extends StatelessWidget {
  const BookingBar({
    super.key,
    required this.title,
    required this.detail,
    required this.busy,
    required this.onReview,
  });

  /// "Bay 2 · Today"
  final String title;

  /// "10:00 – 11:00 · 1 h", or what is still missing.
  final String detail;

  /// True while the booking is being sent.
  final bool busy;

  /// Null until a bay and a start time are picked, which greys the button out.
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 16, 12 + MediaQuery.viewPaddingOf(context).bottom),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.outline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: onReview == null ? c.muted : c.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: busy ? null : onReview,
              style: FilledButton.styleFrom(
                backgroundColor: c.primary,
                foregroundColor: c.onPrimary,
                disabledBackgroundColor: c.outline,
                disabledForegroundColor: c.muted,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              child: busy
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: c.muted),
                        ),
                        const SizedBox(width: 10),
                        const Text('Booking…'),
                      ],
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Review'),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
