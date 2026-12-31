import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../navigation/app_navigator.dart';
import '../../theme/app_colors.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_sheet.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/password_strength.dart';
import 'widgets/primary_button.dart';
import 'widgets/status_banner.dart';

enum SignUpRole {
  evDriver(
    'EV Driver',
    Icons.electric_car_outlined,
    'Find chargers and book a slot',
  ),
  stationOwner(
    'Station Owner',
    Icons.ev_station_outlined,
    'List and run your own station',
  );

  const SignUpRole(this.label, this.icon, this.blurb);

  final String label;
  final IconData icon;
  final String blurb;
}

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key, this.returnWhenSignedIn = false});

  /// Same as on LoginPage: go back to the page that asked for sign in, like a
  /// station being booked, instead of to the home page.
  final bool returnWhenSignedIn;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();

  final _fullName = TextEditingController();
  final _userName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  final _userNameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  SignUpRole _role = SignUpRole.evDriver;
  bool _acceptedTerms = false;
  bool _busy = false;     
  String? _formError;

  @override
  void initState() {
    super.initState();
    // Redraws the strength meter as the password is typed.
    _password.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() => setState(() {});

  @override
  void dispose() {
    _password.removeListener(_onPasswordChanged);

    for (final controller in [
      _fullName,
      _userName,
      _email,
      _phone,
      _password,
      _confirm,
    ]) {
      controller.dispose();
    }
    for (final node in [
      _userNameFocus,
      _emailFocus,
      _phoneFocus,
      _passwordFocus,
      _confirmFocus,
    ]) {
      node.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Validation — the rules match the API's CreateUserRequest
  // ---------------------------------------------------------------------------

  String? _validateFullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your full name.';
    if (v.length < 3) return 'That is too short.';
    return null;
  }

  String? _validateUserName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Pick a user name.';
    if (v.length < 3) return 'User names are at least 3 characters.';
    if (v.contains(' ')) return 'User names cannot contain spaces.';
    return null;
  }

  String? _validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email.';
    if (!v.contains('@') || !v.contains('.')) {
      return 'That does not look like an email address.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null; // optional
    if (v.length < 8) return 'That number looks too short.';
    return null;
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Choose a password.';
    if (v.length < 6) return 'Passwords are at least 6 characters.';
    return null;
  }

  String? _validateConfirm(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Type the password again.';
    if (v != _password.text) return 'The two passwords do not match.';
    return null;
  }

  // ---------------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _formError = null);

    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      setState(() => _formError = 'Please accept the terms to continue.');
      return;
    }

    setState(() => _busy = true);

    final error = await _createAccount();

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _busy = false;
        _formError = error;
      });
      return;
    }

    // The account is there: sign in with what was just typed, so nobody has
    // to type it a second time.
    final userName = _userName.text.trim();
    final notSignedIn = await ApiClient.instance.login(
      identifier: userName,
      password: _password.text,
    );

    if (!mounted) return;

    setState(() => _busy = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          notSignedIn == null
              ? 'Welcome to VoltHub! Your ${_role.label} account is ready.'
              : 'Your account is ready. Sign in to continue.',
        ),
      ),
    );

    if (notSignedIn != null) {
      Navigator.of(context).pop(userName);
      return;
    }

    AppNavigator.afterSignIn(
      context,
      roles: ApiClient.instance.session?.user.roles ?? const <String>[],
      returnToPage: widget.returnWhenSignedIn,
    );
  }

  // Creates the account through POST /api/auth/register. Returns null on
  // success, or the message the API sent back.
  Future<String?> _createAccount() {
    return ApiClient.instance.register(
      fullName: _fullName.text.trim(),
      userName: _userName.text.trim(),
      email: _email.text.trim(),
      phoneNumber: _phone.text.trim(),
      password: _password.text,
      role: _role.label,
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
            final headerHeight = math.min(190.0, math.max(136.0, constraints.maxHeight * 0.24));

            return GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.opaque,
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  children: [
                    AuthHeader(
                      height: headerHeight,
                      title: 'Create account',
                      subtitle: 'Takes less than a minute.',
                    ),
                    AuthSheet(
                      minHeight: math.max(0.0, constraints.maxHeight - headerHeight),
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
          Text('Join VoltHub', style: text.displaySmall),
          const SizedBox(height: 8),
          Text(
            'One account controls every charging bay you are given access to.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 24),

          if (_formError != null) ...[
            StatusBanner(
              message: _formError!,
              onDismiss: () => setState(() => _formError = null),
            ),
            const SizedBox(height: 18),
          ],

          AuthTextField(
            label: 'Full name',
            hint: 'Khaled Al Otaibi',
            icon: Icons.badge_outlined,
            controller: _fullName,
            enabled: !_busy,
            keyboardType: TextInputType.name,
            autofillHints: const [AutofillHints.name],
            validator: _validateFullName,
            onSubmitted: (_) => _userNameFocus.requestFocus(),
          ),
          const SizedBox(height: 14),

          AuthTextField(
            label: 'User name',
            hint: 'khaled',
            icon: Icons.alternate_email_rounded,
            controller: _userName,
            focusNode: _userNameFocus,
            enabled: !_busy,
            autofillHints: const [AutofillHints.newUsername],
            validator: _validateUserName,
            onSubmitted: (_) => _emailFocus.requestFocus(),
          ),
          const SizedBox(height: 18),

          _RoleChoice(
            value: _role,
            enabled: !_busy,
            onChanged: (role) => setState(() => _role = role),
          ),
          const SizedBox(height: 22),

          AuthTextField(
            label: 'Email',
            hint: 'you@example.com',
            icon: Icons.mail_outline,
            controller: _email,
            focusNode: _emailFocus,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: _validateEmail,
            onSubmitted: (_) => _phoneFocus.requestFocus(),
          ),
          const SizedBox(height: 14),

          AuthTextField(
            label: 'Phone (optional)',
            hint: '05XXXXXXXX',
            icon: Icons.phone_outlined,
            controller: _phone,
            focusNode: _phoneFocus,
            enabled: !_busy,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            validator: _validatePhone,
            onSubmitted: (_) => _passwordFocus.requestFocus(),
          ),
          const SizedBox(height: 14),

          AuthTextField(
            label: 'Password',
            hint: 'At least 6 characters',
            icon: Icons.lock_outline,
            controller: _password,
            focusNode: _passwordFocus,
            enabled: !_busy,
            obscure: _obscurePassword,
            onToggleObscure: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            autofillHints: const [AutofillHints.newPassword],
            validator: _validatePassword,
            onSubmitted: (_) => _confirmFocus.requestFocus(),
          ),

          PasswordStrength(password: _password.text),
          const SizedBox(height: 14),

          AuthTextField(
            label: 'Confirm password',
            hint: 'Type it again',
            icon: Icons.lock_reset_outlined,
            controller: _confirm,
            focusNode: _confirmFocus,
            enabled: !_busy,
            obscure: _obscureConfirm,
            onToggleObscure: () =>
                setState(() => _obscureConfirm = !_obscureConfirm),
            textInputAction: TextInputAction.done,
            validator: _validateConfirm,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 6),

          _TermsCheckbox(
            value: _acceptedTerms,
            enabled: !_busy,
            onChanged: (v) => setState(() => _acceptedTerms = v),
          ),
          const SizedBox(height: 16),

          PrimaryButton(
            label: 'Create account',
            busyLabel: 'Creating…',
            busy: _busy,
            onPressed: _submit,
          ),
          const SizedBox(height: 18),

          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Already have an account?', style: text.bodyMedium),
                TextButton(
                  onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
                  style: TextButton.styleFrom(
                    foregroundColor: c.primary,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Sign in',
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

class _RoleChoice extends StatelessWidget {
  const _RoleChoice({
    required this.value,
    required this.onChanged,
    required this.enabled,
  });

  final SignUpRole value;
  final ValueChanged<SignUpRole> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('I am', style: text.titleMedium),
        const SizedBox(height: 9),
        Row(
          children: [
            for (final role in SignUpRole.values) ...[
              Expanded(
                child: _RoleCard(
                  role: role,
                  selected: role == value,
                  enabled: enabled,
                  onTap: () => onChanged(role),
                ),
              ),
              if (role != SignUpRole.values.last) const SizedBox(width: 11),
            ],
          ],
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final SignUpRole role;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      height: 124,
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        selected: selected,
        button: true,
        label: role.label,
        child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding: const EdgeInsets.fromLTRB(13, 12, 11, 13),
          decoration: BoxDecoration(
            color: selected ? c.primaryWash : c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? c.primary : c.outline,
              width: selected ? 1.6 : 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(
                    role.icon,
                    size: 22,
                    color: selected ? c.primary : c.muted,
                  ),
                  _RadioDot(selected: selected),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                role.label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                  color: selected ? c.ink : c.inkSoft,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                role.blurb,
                style: TextStyle(fontSize: 12, height: 1.4, color: c.muted),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 19,
      height: 19,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? c.primary : c.outlineStrong,
          width: selected ? 5.5 : 1.6,
        ),
      ),
    );
  }
}

class _TermsCheckbox extends StatelessWidget {
  const _TermsCheckbox({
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
        padding: const EdgeInsets.fromLTRB(2, 12, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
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
            const SizedBox(width: 11),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 13.5, height: 1.5, color: c.inkSoft),
                    children: [
                      const TextSpan(text: 'I agree to the '),
                      TextSpan(
                        text: 'terms of use',
                        style: TextStyle(
                          color: c.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(text: ' and the '),
                      TextSpan(
                        text: 'privacy policy',
                        style: TextStyle(
                          color: c.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
