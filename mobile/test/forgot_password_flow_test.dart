// Forgot password from start to finish on the real page, with a fake API in
// place of the network: email, a wrong code, the right code, a new password,
// and "Password changed".
//
// This file has to stay on its own: ApiClient is created once per test file,
// and here it must be created inside http.runWithClient so it talks to the
// fake API below instead of the real one.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:volthub/features/auth/forgot_password_page.dart';
import 'package:volthub/features/auth/widgets/auth_text_field.dart';
import 'package:volthub/theme/app_theme.dart';

/// The code the fake API emailed.
const rightCode = '123456';

class FakeApi {
  /// When set, POST /api/auth/forgot-password answers 409 with this message.
  String? refuseWith;

  final requests = <http.Request>[];

  Iterable<http.Request> to(String path) => requests.where((r) => r.url.path == path);

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    final body = request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;

    if (path == '/api/auth/forgot-password') {
      if (refuseWith != null) return _json({'success': false, 'message': refuseWith}, status: 409);
      return _json({'success': true, 'message': 'If this email has a VoltHub account, a code is on its way.'});
    }

    if (path == '/api/auth/verify-reset-code' || path == '/api/auth/reset-password') {
      if (body['code'] != rightCode) {
        return _json({
          'success': false,
          'message': 'One or more validation errors occurred.',
          'errors': {
            'Code': ['That code is not right. 4 tries left.'],
          },
        }, status: 400);
      }

      return _json({'success': true, 'message': 'ok'});
    }

    return _json({'success': false, 'message': 'Not in the fake API: $path'}, status: 404);
  }

  static http.Response _json(Map<String, dynamic> body, {int status = 200}) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
}

/// The text box inside the AuthTextField labelled [label].
Finder field(String label) =>
    find.descendant(of: find.widgetWithText(AuthTextField, label), matching: find.byType(TextField));

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  // A 390 wide phone. The test font draws every letter as a full square, so
  // "Reset password" plus its icon is wider here than on a real screen.
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(1170, 2532);
    binding.platformDispatcher.views.first.devicePixelRatio = 3;
  });

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize();
    binding.platformDispatcher.views.first.resetDevicePixelRatio();
  });

  final api = FakeApi();

  testWidgets('email, wrong code, right code, new password, "Password changed"', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const ForgotPasswordPage()));

      // Step 1: nothing is sent until the email looks like one.
      await tapText(tester, 'Send code');
      expect(find.text('Enter the email on your account.'), findsOneWidget);
      expect(api.requests, isEmpty);

      await tester.enterText(field('Email'), ' lina@volthub.local ');
      await tester.tap(find.text('Send code'));
      await tester.pump();
      await tester.pump();

      final sent = jsonDecode(api.to('/api/auth/forgot-password').single.body) as Map<String, dynamic>;
      expect(sent['email'], 'lina@volthub.local');

      // Step 2, with the resend button counting down.
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.text('Send a new code in 60s'), findsOneWidget);

      // Letters are dropped; the sixth digit checks the code by itself.
      await tester.enterText(field('Code'), '11a1111');
      await tester.pump();
      await tester.pump();
      expect(api.to('/api/auth/verify-reset-code'), hasLength(1));
      expect(jsonDecode(api.to('/api/auth/verify-reset-code').single.body)['code'], '111111');
      expect(find.text('That code is not right. 4 tries left.'), findsOneWidget);

      // Let the countdown run out: the button can be pressed again.
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Send a new code in 30s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.text('Did not get it? Send a new code'), findsOneWidget);

      await tester.enterText(field('Code'), rightCode);
      await tester.pumpAndSettle();
      expect(api.to('/api/auth/verify-reset-code'), hasLength(2));

      // Step 3: the two boxes must match before anything is sent.
      expect(find.text('Choose a new password'), findsOneWidget);

      await tester.enterText(field('New password'), 'Volt@2026');
      await tester.enterText(field('Confirm new password'), 'Volt@2027');
      await tapText(tester, 'Reset password');
      expect(find.text('The two passwords do not match.'), findsOneWidget);
      expect(api.to('/api/auth/reset-password'), isEmpty);

      await tester.enterText(field('Confirm new password'), 'Volt@2026');
      await tapText(tester, 'Reset password');

      final reset = jsonDecode(api.to('/api/auth/reset-password').single.body) as Map<String, dynamic>;
      expect(reset, {
        'email': 'lina@volthub.local',
        'code': rightCode,
        'newPassword': 'Volt@2026',
        'confirmPassword': 'Volt@2026',
      });

      expect(find.text('Password changed'), findsOneWidget);
      expect(find.text('Back to sign in'), findsOneWidget);
    }, () => MockClient(api.handle));
  });

  testWidgets('when the email cannot be sent, the reason shows and the page stays on step 1', (tester) async {
    api
      ..requests.clear()
      ..refuseWith = 'We could not send the email right now. Please try again in a minute.';

    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const ForgotPasswordPage()));

      await tester.enterText(field('Email'), 'lina@volthub.local');
      await tapText(tester, 'Send code');

      expect(find.text('We could not send the email right now. Please try again in a minute.'), findsOneWidget);
      expect(find.text('Forgot your password?'), findsOneWidget);
      expect(find.text('Check your email'), findsNothing);
    }, () => MockClient(api.handle));
  });
}
