import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// Quiet text button that closes the screen and lands back on sign in.
//
// Used by: ForgotEmailStep, ResetCodeStep and NewPasswordStep.
class BackToSignIn extends StatelessWidget {
  const BackToSignIn({super.key, required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Center(
      child: TextButton.icon(
        onPressed: enabled ? () => Navigator.of(context).maybePop() : null,
        icon: const Icon(Icons.arrow_back_rounded, size: 17),
        label: const Text(
          'Back to sign in',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        style: TextButton.styleFrom(
          foregroundColor: c.inkSoft,
          minimumSize: const Size(0, 48),
        ),
      ),
    );
  }
}
