import 'package:flutter/material.dart';

import 'auth_text_field.dart';
import 'back_to_sign_in.dart';
import 'primary_button.dart';
import 'status_banner.dart';

// Forgot password, step 1 of 3: the email that should get the code.
// Only draws the form; the page owns the controller and makes the API call.
//
// Used by: ForgotPasswordPage.
class ForgotEmailStep extends StatelessWidget {
  const ForgotEmailStep({
    super.key,
    required this.formKey,
    required this.email,
    required this.busy,
    required this.error,
    required this.onDismissError,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController email;
  final bool busy;

  /// The API's message after a failed try, or null.
  final String? error;
  final VoidCallback onDismissError;
  final VoidCallback onSubmit;

  static String? validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter the email on your account.';
    if (!v.contains('@') || !v.contains('.')) {
      return 'That does not look like an email address.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Forgot your password?', style: text.displaySmall),
          const SizedBox(height: 8),
          Text(
            'Enter the email on your VoltHub account and we will send you a '
            '6 digit code to set a new password.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 26),

          if (error != null) ...[
            StatusBanner(message: error!, onDismiss: onDismissError),
            const SizedBox(height: 18),
          ],

          AuthTextField(
            label: 'Email',
            hint: 'you@example.com',
            icon: Icons.mail_outline,
            controller: email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            validator: validateEmail,
            onSubmitted: (_) => onSubmit(),
          ),
          const SizedBox(height: 22),

          PrimaryButton(
            label: 'Send code',
            busyLabel: 'Sending…',
            busy: busy,
            onPressed: onSubmit,
            icon: Icons.send_rounded,
          ),
          const SizedBox(height: 14),

          BackToSignIn(enabled: !busy),

          const Spacer(),
          const SizedBox(height: 20),

          Center(
            child: Text(
              'Still stuck? An administrator can reset it for you.',
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
