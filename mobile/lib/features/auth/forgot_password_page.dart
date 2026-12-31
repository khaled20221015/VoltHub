import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/step_transition.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_sheet.dart';
import 'widgets/forgot_email_step.dart';
import 'widgets/new_password_step.dart';
import 'widgets/reset_code_step.dart';
import 'widgets/reset_done_step.dart';

// Forgot password, in one screen that walks through three steps:
//
//   email ──► code ──► newPassword ──► done
//
// 1. POST /api/auth/forgot-password    emails a 6 digit code
// 2. POST /api/auth/verify-reset-code  checks the code
// 3. POST /api/auth/reset-password     sets the new password with the code
//
// This page keeps everything the steps share (the text, busy, the error, the
// resend countdown) and makes the calls. Each step in widgets/ only draws.
enum _Step { email, code, newPassword, done }

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  /// Matches ResendCooldownSeconds in the API; asking sooner sends nothing new.
  static const _resendSeconds = 60;

  final _emailForm = GlobalKey<FormState>();
  final _codeForm = GlobalKey<FormState>();
  final _passwordForm = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  _Step _step = _Step.email;
  bool _busy = false;
  String? _error;

  Timer? _resendTimer;
  int _secondsUntilResend = 0;

  /// The last code sent for checking, so the automatic check does not repeat
  /// the same wrong code and use up a try.
  String? _lastCheckedCode;

  @override
  void initState() {
    super.initState();
    _code.addListener(_onCodeChanged);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _code.removeListener(_onCodeChanged);
    for (final c in [_email, _code, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _emailText => _email.text.trim();

  // ---------------------------------------------------------------------------
  // Step 1: send the code
  // ---------------------------------------------------------------------------

  Future<void> _sendCode() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!_emailForm.currentState!.validate()) return;

    setState(() => _busy = true);

    final error = await ApiClient.instance.forgotPassword(_emailText);

    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = error;

      if (error == null) {
        _code.clear();
        _lastCheckedCode = null;
        _step = _Step.code;
      }
    });

    if (error == null) _startResendCountdown();
  }

  Future<void> _resendCode() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    final error = await ApiClient.instance.forgotPassword(_emailText);

    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = error;
    });

    if (error == null) {
      _code.clear();
      _lastCheckedCode = null;
      _startResendCountdown();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A new code is on its way. The old one no longer works.')),
      );
    }
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsUntilResend = _resendSeconds);

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();

      setState(() => _secondsUntilResend--);

      if (_secondsUntilResend <= 0) timer.cancel();
    });
  }

  void _changeEmail() {
    _resendTimer?.cancel();
    setState(() {
      _error = null;
      _secondsUntilResend = 0;
      _step = _Step.email;
    });
  }

  // ---------------------------------------------------------------------------
  // Step 2: check the code
  // ---------------------------------------------------------------------------

  /// Checks by itself once the sixth digit is typed.
  void _onCodeChanged() {
    final code = _code.text;

    if (_step == _Step.code && !_busy && code.length == 6 && code != _lastCheckedCode) {
      _verifyCode();
    }
  }

  Future<void> _verifyCode() async {
    final code = _code.text.trim();

    // Set before unfocus: closing the keyboard can touch the text and call
    // _onCodeChanged again, which must not start a second check.
    _lastCheckedCode = code;

    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!_codeForm.currentState!.validate()) return;

    setState(() => _busy = true);

    final error = await ApiClient.instance.verifyResetCode(
      email: _emailText,
      code: code,
    );

    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = error;

      if (error == null) {
        _resendTimer?.cancel();
        _step = _Step.newPassword;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Step 3: set the new password
  // ---------------------------------------------------------------------------

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!_passwordForm.currentState!.validate()) return;

    setState(() => _busy = true);

    final error = await ApiClient.instance.resetPassword(
      email: _emailText,
      code: _code.text.trim(),
      newPassword: _password.text,
      confirmPassword: _confirm.text,
    );

    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = error;

      if (error == null) {
        _password.clear();
        _confirm.clear();
        _step = _Step.done;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  (String, String?) get _headerText => switch (_step) {
        _Step.email => ('Reset password', 'We will email you a code.'),
        _Step.code => ('Check your email', 'Enter the 6 digit code.'),
        _Step.newPassword => ('New password', 'Almost done.'),
        _Step.done => ('All set', null),
      };

  Widget _buildStep() {
    void dismissError() => setState(() => _error = null);

    return switch (_step) {
      _Step.email => ForgotEmailStep(
          formKey: _emailForm,
          email: _email,
          busy: _busy,
          error: _error,
          onDismissError: dismissError,
          onSubmit: _sendCode,
        ),
      _Step.code => ResetCodeStep(
          formKey: _codeForm,
          email: _emailText,
          code: _code,
          busy: _busy,
          error: _error,
          onDismissError: dismissError,
          onSubmit: _verifyCode,
          secondsUntilResend: _secondsUntilResend,
          onResend: _resendCode,
          onChangeEmail: _changeEmail,
        ),
      _Step.newPassword => NewPasswordStep(
          formKey: _passwordForm,
          password: _password,
          confirm: _confirm,
          busy: _busy,
          error: _error,
          onDismissError: dismissError,
          onSubmit: _resetPassword,
        ),
      _Step.done => ResetDoneStep(
          // Sign in opens with the email already in it.
          onBackToSignIn: () => Navigator.of(context).pop(_emailText),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (title, subtitle) = _headerText;

    final page = AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.brandTop,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final headerHeight = math.min(200.0, math.max(140.0, constraints.maxHeight * 0.26));

            return GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.opaque,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  children: [
                    AuthHeader(
                      height: headerHeight,
                      title: title,
                      subtitle: subtitle,
                    ),
                    AuthSheet(
                      minHeight:
                          math.max(0.0, constraints.maxHeight - headerHeight),
                      child: StepTransition(step: _step.index, child: _buildStep()),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    // Back in the middle goes to the email step, not out of the page. "Back to
    // sign in" is the way out from any step.
    return PopScope(
      canPop: _step == _Step.email || _step == _Step.done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _changeEmail();
      },
      child: page,
    );
  }
}
