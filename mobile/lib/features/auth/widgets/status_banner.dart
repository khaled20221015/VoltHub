import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

enum StatusTone { error, success }

// One banner for both outcomes, so a red failure and a green confirmation sit
// in exactly the same place and shape.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.tone = StatusTone.error,
    this.onDismiss,
  });

  final String message;
  final StatusTone tone;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isError = tone == StatusTone.error;

    final accent = isError ? c.danger : c.success;
    final wash = isError ? c.dangerWash : c.success.withValues(alpha: 0.10);

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(14, 12, onDismiss == null ? 14 : 6, 12),
        decoration: BoxDecoration(
          color: wash,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: accent.withValues(alpha: 0.32)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              size: 19,
              color: accent,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                message,
                style: TextStyle(fontSize: 14, height: 1.45, color: accent),
              ),
            ),
            if (onDismiss != null)
              SizedBox(
                width: 34,
                height: 34,
                child: IconButton(
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close, size: 17),
                  color: accent,
                  padding: EdgeInsets.zero,
                  tooltip: 'Dismiss',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
