import 'package:flutter/material.dart';

import 'auth_text_field.dart';
import 'back_to_sign_in.dart';
import 'password_strength.dart';
import 'primary_button.dart';
import 'status_banner.dart';

// Forgot password, step 3 of 3: the new password, typed twice.
// Same rules as sign up: at least 6 characters and both boxes the same.
// Keeps only the show/hide toggles to itself; the page owns the text.
//
// Used by: ForgotPasswordPage.
class NewPasswordStep extends StatefulWidget {
  const NewPasswordStep({
    super.key,
    required this.formKey,
    required this.password,
    required this.confirm,
    required this.busy,
    required this.error,
    required this.onDismissError,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController password;
  final TextEditingController confirm;
  final bool busy;
  final String? error;
  final VoidCallback onDismissError;
  final VoidCallback onSubmit;

  @override
  State<NewPasswordStep> createState() => _NewPasswordStepState();
}

class _NewPasswordStepState extends State<NewPasswordStep> {
  final _confirmFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _confirmFocus.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Choose a new password.';
    if (v.length < 6) return 'Passwords are at least 6 characters.';
    return null;
  }

  String? _validateConfirm(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Type the password again.';
    if (v != widget.password.text) return 'The two passwords do not match.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Form(
      key: widget.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Choose a new password', style: text.displaySmall),
          const SizedBox(height: 8),
          Text(
            'The code is right. Pick a new password for your account. '
            'Any device still signed in will be signed out.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 26),

          if (widget.error != null) ...[
            StatusBanner(message: widget.error!, onDismiss: widget.onDismissError),
            const SizedBox(height: 18),
          ],

          AuthTextField(
            label: 'New password',
            hint: 'At least 6 characters',
            icon: Icons.lock_outline,
            controller: widget.password,
            enabled: !widget.busy,
            autofocus: true,
            obscure: _obscurePassword,
            onToggleObscure: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            autofillHints: const [AutofillHints.newPassword],
            validator: _validatePassword,
            onSubmitted: (_) => _confirmFocus.requestFocus(),
          ),

          // Rebuilds only the bars on each key press, not the whole step.
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.password,
            builder: (context, value, _) => PasswordStrength(password: value.text),
          ),
          const SizedBox(height: 14),

          AuthTextField(
            label: 'Confirm new password',
            hint: 'Type it again',
            icon: Icons.lock_reset_outlined,
            controller: widget.confirm,
            focusNode: _confirmFocus,
            enabled: !widget.busy,
            obscure: _obscureConfirm,
            onToggleObscure: () =>
                setState(() => _obscureConfirm = !_obscureConfirm),
            textInputAction: TextInputAction.done,
            validator: _validateConfirm,
            onSubmitted: (_) => widget.onSubmit(),
          ),
          const SizedBox(height: 22),

          PrimaryButton(
            label: 'Reset password',
            busyLabel: 'Saving…',
            busy: widget.busy,
            onPressed: widget.onSubmit,
            icon: Icons.check_rounded,
          ),
          const SizedBox(height: 14),

          BackToSignIn(enabled: !widget.busy),

          const Spacer(),
        ],
      ),
    );
  }
}
