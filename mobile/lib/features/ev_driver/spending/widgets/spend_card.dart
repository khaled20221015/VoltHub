import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../../../../widgets/section_title.dart';

// A titled box for one part of the spending screen: the chart, the split of
// this month, or the list of places.
//
// Used by: SpendingPage.
/// A titled white box, the same one three times down the page.
class SpendCard extends StatelessWidget {
  const SpendCard({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
