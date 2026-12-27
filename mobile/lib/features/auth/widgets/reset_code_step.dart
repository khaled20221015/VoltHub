import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/app_colors.dart';
import 'auth_text_field.dart';
import 'back_to_sign_in.dart';
import 'primary_button.dart';
import 'status_banner.dart';

// Forgot password, step 2 of 3: type the 6 digit code from the email.
// Digits only, at most 6. The page checks the code by itself as soon as the
// sixth digit is typed, so the button is there for when that failed.
//
// Used by: ForgotPasswordPage.
class ResetCodeStep extends StatelessWidget {
  const ResetCodeStep({
    super.key,
    required this.formKey,
    required this.email,
    required this.code,
    required this.busy,
    required this.error,
    required this.onDismissError,
    required this.onSubmit,
    required this.secondsUntilResend,
    required this.onResend,
    required this.onChangeEmail,
  });

  final GlobalKey<FormState> formKey;

  /// Where the code went, shown so a typo in it is easy to spot.
  final String email;
  final TextEditingController code;
  final bool busy;
  final String? error;
  final VoidCallback onDismissError;
  final VoidCallback onSubmit;

  /// 0 when "Send a new code" can be pressed; otherwise the countdown.
  final int secondsUntilResend;
  final VoidCallback onResend;
  final VoidCallback onChangeEmail;

  static String? validateCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter the code from the email.';
    if (v.length != 6) return 'The code is 6 digits.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    final canResend = !busy && secondsUntilResend == 0;

    return Form(
      key: formKey,
      child: Column(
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
              child: Icon(Icons.mark_email_read_outlined,
                  size: 36, color: c.success),
            ),
          ),
          const SizedBox(height: 20),

          Text.rich(
            TextSpan(
              style: text.bodyLarge,
              children: [
                const TextSpan(text: 'If '),
                TextSpan(
                  text: email,
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                ),
                const TextSpan(
                  text: ' has a VoltHub account, we sent it a 6 digit code. '
                      'It works for 15 minutes.',
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          if (error != null) ...[
            StatusBanner(message: error!, onDismiss: onDismissError),
            const SizedBox(height: 18),
          ],

          AuthTextField(
            label: 'Code',
            hint: '6 digits',
            icon: Icons.pin_outlined,
            controller: code,
            enabled: !busy,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            validator: validateCode,
            onSubmitted: (_) => onSubmit(),
          ),
          const SizedBox(height: 22),

          PrimaryButton(
            label: 'Verify code',
            busyLabel: 'Checking…',
            busy: busy,
            onPressed: onSubmit,
            icon: Icons.verified_outlined,
          ),
          const SizedBox(height: 10),

          Center(
            child: TextButton(
              onPressed: canResend ? onResend : null,
              style: TextButton.styleFrom(
                foregroundColor: c.primary,
                minimumSize: const Size(0, 48),
              ),
              child: Text(
                secondsUntilResend > 0
                    ? 'Send a new code in ${secondsUntilResend}s'
                    : 'Did not get it? Send a new code',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ),

          Center(
            child: TextButton(
              onPressed: busy ? null : onChangeEmail,
              style: TextButton.styleFrom(
                foregroundColor: c.inkSoft,
                minimumSize: const Size(0, 44),
              ),
              child: const Text(
                'Use a different email',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ),

          BackToSignIn(enabled: !busy),

          const Spacer(),
          const SizedBox(height: 20),

          Center(
            child: Text(
              'Check your spam folder before asking for a new code.',
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
