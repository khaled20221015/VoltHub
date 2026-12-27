import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../admin/admin_home_page.dart';
import '../ev_driver/ev_driver_home_page.dart';
import '../profile/profile_page.dart';
import '../station_owner/station_owner_home_page.dart';
import '../../theme/app_colors.dart';
import 'forgot_password_page.dart';
import 'sign_up_page.dart';
import 'widgets/auth_sheet.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/login_header.dart';
import 'widgets/primary_button.dart';
import 'widgets/status_banner.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.returnWhenSignedIn = false});

  /// True when sign in was asked for in the middle of something, like booking
  /// on a station page: go back there afterwards instead of to the home screen.
  final bool returnWhenSignedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _obscure = true;
  bool _remember = true;
  bool _busy = false;

  
  String? _formError;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Validation
  // ---------------------------------------------------------------------------

  String? _validateIdentifier(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your user name or email.';
    if (v.length < 3) return 'That is too short to be a user name.';
    return null;
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter your password.';
    if (v.length < 6) return 'Passwords are at least 6 characters.';
    return null;
  }

  // ---------------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    setState(() => _formError = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);

    final error = await _signIn(
      identifier: _identifier.text.trim(),
      password: _password.text,
    );

    if (!mounted) return;

    setState(() {
      _busy = false;
      _formError = error;
    });

    if (error == null) {
      if (widget.returnWhenSignedIn) {
        Navigator.of(context).pop();
        return;
      }

      // Each role has its own home screen. An account with none of the three
      // roles lands on My profile, which works for anyone signed in.
      final roles = ApiClient.instance.session?.user.roles ?? const <String>[];

      final Widget home = roles.contains('Admin')
          ? const AdminHomePage()
          : roles.contains('Station Owner')
              ? const StationOwnerHomePage()
              : roles.contains('EV Driver')
                  ? const EvDriverHomePage()
                  : const ProfilePage();

      // Replace, not push: back from a role home belongs on the map, not on a
      // sign in form that has already been used.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => home),
      );
    }
  }

  // Signs in against VoltHubAPI. Returns null on success, or the message the
  // API sent back. The token it hands over is kept by ApiClient.
  Future<String?> _signIn({
    required String identifier,
    required String password,
  }) {
    return ApiClient.instance.login(
      identifier: identifier,
      password: password,
    );
  }

  void _openForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ForgotPasswordPage()),
    );
  }

  void _openSignUp() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SignUpPage()),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.brandTop,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final headerHeight =
                math.min(248.0, math.max(150.0, constraints.maxHeight * 0.32));

            final sheetMinHeight =
                math.max(0.0, constraints.maxHeight - headerHeight);

            return GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.opaque,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  children: [
                    LoginHeader(height: headerHeight),
                    AuthSheet(
                      minHeight: sheetMinHeight,
                      child: _buildForm(context),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Welcome back', style: text.displaySmall),
          const SizedBox(height: 8),
          Text(
            'Sign in to control your chargers.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 26),

          if (_formError != null) ...[
            StatusBanner(
              message: _formError!,
              onDismiss: () => setState(() => _formError = null),
            ),
            const SizedBox(height: 18),
          ],

          AuthTextField(
            label: 'User name or email',
            hint: 'admin',
            icon: Icons.person_outline,
            controller: _identifier,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            validator: _validateIdentifier,
            onSubmitted: (_) => _passwordFocus.requestFocus(),
          ),
          const SizedBox(height: 16),

          
          AuthTextField(
            label: 'Password',
            hint: '••••••••',
            icon: Icons.lock_outline,
            controller: _password,
            focusNode: _passwordFocus,
            enabled: !_busy,
            obscure: _obscure,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            validator: _validatePassword,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 4),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _RememberMe(
                value: _remember,
                enabled: !_busy,
                onChanged: (v) => setState(() => _remember = v),
              ),
              TextButton(
                onPressed: _busy ? null : _openForgotPassword,
                style: TextButton.styleFrom(
                  foregroundColor: c.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 48),
                ),
                child: const Text(
                  'Forgot password?',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          PrimaryButton(
            label: 'Sign in',
            busyLabel: 'Signing in…',
            busy: _busy,
            onPressed: _submit,
          ),

          const SizedBox(height: 28),
          const Spacer(),

          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('No account yet?', style: text.bodyMedium),
                TextButton(
                  onPressed: _busy ? null : _openSignUp,
                  style: TextButton.styleFrom(
                    foregroundColor: c.primary,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Create one',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Pieces
// -----------------------------------------------------------------------------

/// The rounded sheet the form sits on. It always reaches the bottom of the
/// screen, and grows past it when the content or the keyboard needs the room.
class _RememberMe extends StatelessWidget {
  const _RememberMe({
    required this.value,
    required this.onChanged,
    required this.enabled,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: enabled ? () => onChanged(!value) : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 10, 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                value: value,
                onChanged: enabled ? (v) => onChanged(v ?? false) : null,
                activeColor: c.primary,
                checkColor: c.onPrimary,
                side: BorderSide(color: c.outlineStrong, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Keep me signed in',
              style: TextStyle(fontSize: 14, color: c.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}
