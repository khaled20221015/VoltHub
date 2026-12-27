import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// One half of the opening hours row: a label, the time, and a tap to change
// it. Two of them sit side by side on the details step.
//
// Used by: AddChargerPage.
/// One half of the opening hours row: a label and the time, tap to change.
class TimeTile extends StatelessWidget {
  const TimeTile({
    super.key,required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, size: 18, color: c.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: TextStyle(fontSize: 11.5, color: c.muted)),
                  Text(
                    value,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink),
                  ),
                ],
              ),
            ),
            Icon(Icons.edit_outlined, size: 16, color: c.muted),
          ],
        ),
      ),
    );
  }
}
