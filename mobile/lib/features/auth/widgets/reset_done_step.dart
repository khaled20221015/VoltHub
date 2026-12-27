import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import 'primary_button.dart';

// Forgot password, the end: the password is changed, go sign in with it.
//
// Used by: ForgotPasswordPage.
class ResetDoneStep extends StatelessWidget {
  const ResetDoneStep({super.key, required this.onBackToSignIn});

  final VoidCallback onBackToSignIn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: c.success.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle_outline, size: 38, color: c.success),
          ),
        ),
        const SizedBox(height: 24),

        Text(
          'Password changed',
          style: text.displaySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),

        Text(
          'You can sign in with your new password now.',
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),

        PrimaryButton(
          label: 'Back to sign in',
          busyLabel: '',
          busy: false,
          onPressed: onBackToSignIn,
          icon: Icons.login_rounded,
        ),

        const Spacer(),
      ],
    );
  }
}
