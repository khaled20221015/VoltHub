
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';


class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.note});

  final String text;

  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: c.muted,
            ),
          ),
        ),
        if (note != null)
          Text(note!, style: TextStyle(fontSize: 12, color: c.muted)),
      ],
    );
  }
}
