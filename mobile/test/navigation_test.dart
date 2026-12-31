// Where the app goes after each finished action, and where "back" goes from
// there (navigation/app_navigator.dart), with a fake API in place of the network.
//
// The map is played by a plain page: it is always the first one on the stack.
//
// This file has to stay on its own: ApiClient is created once per test file,
// and here it must be created inside http.runWithClient so it talks to the
// fake API below instead of the real one.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:volthub/core/api_client.dart';
import 'package:volthub/core/booking.dart';
import 'package:volthub/core/wallet_store.dart';
import 'package:volthub/features/auth/forgot_password_page.dart';
import 'package:volthub/features/auth/login_page.dart';
import 'package:volthub/features/auth/sign_up_page.dart';
import 'package:volthub/features/auth/widgets/auth_text_field.dart';
import 'package:volthub/features/booking/my_bookings_page.dart';
import 'package:volthub/features/ev_driver/ev_driver_home_page.dart';
import 'package:volthub/features/map/add_charger_page.dart';
import 'package:volthub/features/station_owner/status/my_station_status_page.dart';
import 'package:volthub/features/wallet/wallet_page.dart';
import 'package:volthub/navigation/app_navigator.dart';
import 'package:volthub/theme/app_theme.dart';

/// False: the account is made but signing in with it fails.
bool signInWorks = true;

Future<http.Response> answer(http.Request request) async {
  final path = request.url.path;
  Object? data;
  var success = true;

  if (path == '/api/auth/login') {
    success = signInWorks;
    data = {
      'accessToken': 'test',
      'refreshToken': '',
      'user': {'id': 9, 'userName': 'lina', 'email': 'lina@volthub.local', 'fullName': 'Lina', 'roles': ['EV Driver']},
    };
  } else if (path == '/api/bookings/mine') {
    data = <Object>[];
  } else if (path == '/api/owner/status') {
    data = {'serverNow': '2026-09-14T13:00:00', 'places': <Object>[]};
  } else if (path.startsWith('/api/wallet')) {
    data = {'balance': 10, 'currency': 'JOD', 'transactions': <Object>[]};
  }

  return http.Response(
    jsonEncode({'success': success, 'message': success ? 'ok' : 'Try again later.', 'data': data}),
    success ? 200 : 400,
    headers: {'content-type': 'application/json'},
  );
}

final client = MockClient(answer);

final booking = Booking.fromJson({
  'id': 11,
  'chargerName': 'Al Olaya Hub',
  'bayId': 1,
  'bayLabel': 'Bay 1',
  'startAt': '2026-09-15T10:00:00',
  'endAt': '2026-09-15T11:00:00',
  'currency': 'JOD',
  'status': 'Confirmed',
});

final navigatorKey = GlobalKey<NavigatorState>();
NavigatorState get navigator => navigatorKey.currentState!;

Route<void> plain(String text) =>
    MaterialPageRoute<void>(builder: (_) => Scaffold(body: Center(child: Text(text))));

Finder field(String label) =>
    find.descendant(of: find.widgetWithText(AuthTextField, label), matching: find.byType(TextField));

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// What the phone's own back button does.
Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> fillSignUp(WidgetTester tester) async {
  await tester.enterText(field('Full name'), 'Lina Test');
  await tester.enterText(field('User name'), 'lina');
  await tester.enterText(field('Email'), 'lina@volthub.local');
  await tester.enterText(field('Password'), 'Volt@2026');
  await tester.enterText(field('Confirm password'), 'Volt@2026');
  await tester.ensureVisible(find.byType(Checkbox));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(Checkbox));
  await tapText(tester, 'Create account');
}

void main() {
  // Wider than a phone: the test font draws every letter as a full square.
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first;
    view.physicalSize = const Size(2100, 3000);
    view.devicePixelRatio = 3;
    signInWorks = true;
  });

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  void check(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) => http.runWithClient(() async {
          ApiClient.instance.session = null;
          WalletStore.instance.clear();

          await tester.pumpWidget(MaterialApp(
            navigatorKey: navigatorKey,
            theme: AppTheme.light,
            home: const Scaffold(body: Center(child: Text('MAP'))),
          ));

          await body(tester);
        }, () => client));
  }

  check('after booking, back goes to the home page and not to the station', (tester) async {
    navigator.push(AppNavigator.homePage(['EV Driver']));
    navigator.push(plain('SECOND MAP'));
    navigator.push(plain('STATION'));
    await tester.pumpAndSettle();

    AppNavigator.afterBooking(tester.element(find.text('STATION')), booking);
    await tester.pumpAndSettle();
    expect(find.byType(MyBookingsPage), findsOneWidget);

    await back(tester);
    expect(find.byType(EvDriverHomePage), findsOneWidget);

    await back(tester);
    expect(find.text('MAP'), findsOneWidget);
  });

  check('booked straight from the first map, back goes to the map', (tester) async {
    navigator.push(plain('STATION'));
    await tester.pumpAndSettle();

    AppNavigator.afterBooking(tester.element(find.text('STATION')), booking);
    await tester.pumpAndSettle();
    expect(find.byType(MyBookingsPage), findsOneWidget);

    await back(tester);
    expect(find.text('MAP'), findsOneWidget);
  });

  check('after a station request, My station status opens and says it was sent', (tester) async {
    navigator.push(plain('ADD FORM'));
    await tester.pumpAndSettle();

    AppNavigator.afterAddingStation(tester.element(find.text('ADD FORM')), 'Rainbow Street');
    await tester.pumpAndSettle();

    expect(find.byType(MyStationStatusPage), findsOneWidget);
    expect(find.textContaining('Your request to add Rainbow Street was sent'), findsOneWidget);

    await back(tester);
    expect(find.text('MAP'), findsOneWidget);
  });

  check('signing up signs in and opens the home page; back goes to the map', (tester) async {
    navigator.push(AppNavigator.authPage<void>(const LoginPage()));
    await tester.pumpAndSettle();
    await tapText(tester, 'Create one');
    await fillSignUp(tester);

    expect(find.byType(EvDriverHomePage), findsOneWidget);
    expect(find.textContaining('Welcome to VoltHub!'), findsOneWidget);

    await back(tester);
    expect(find.text('MAP'), findsOneWidget);
  });

  check('signing up in the middle of booking returns to the station', (tester) async {
    navigator.push(plain('STATION'));
    navigator.push(AppNavigator.authPage<void>(const LoginPage(returnWhenSignedIn: true)));
    await tester.pumpAndSettle();
    await tapText(tester, 'Create one');
    await fillSignUp(tester);

    expect(find.text('STATION'), findsOneWidget);
    expect(ApiClient.instance.isSignedIn, isTrue);
  });

  check('account made but not signed in: sign in opens with the user name', (tester) async {
    signInWorks = false;
    navigator.push(AppNavigator.authPage<void>(const LoginPage()));
    await tester.pumpAndSettle();
    await tapText(tester, 'Create one');
    await fillSignUp(tester);

    expect(find.byType(SignUpPage), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('lina'), findsOneWidget);
  });

  check('forgot password: back in the middle returns to the email step', (tester) async {
    navigator.push(AppNavigator.authPage<String>(const ForgotPasswordPage()));
    await tester.pumpAndSettle();

    await tester.enterText(field('Email'), 'lina@volthub.local');
    await tester.tap(find.text('Send code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Check your email'), findsOneWidget);

    await back(tester);
    expect(find.text('Forgot your password?'), findsOneWidget);

    await back(tester);
    expect(find.text('MAP'), findsOneWidget);
  });

  check('password changed: sign in opens with the email already in it', (tester) async {
    navigator.push(AppNavigator.authPage<void>(const LoginPage()));
    await tester.pumpAndSettle();
    await tapText(tester, 'Forgot password?');

    await tester.enterText(field('Email'), 'lina@volthub.local');
    await tester.tap(find.text('Send code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(field('Code'), '123456');
    await tester.pumpAndSettle();
    await tester.enterText(field('New password'), 'Volt@2026');
    await tester.enterText(field('Confirm new password'), 'Volt@2026');
    await tapText(tester, 'Reset password');
    await tapText(tester, 'Back to sign in');

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('lina@volthub.local'), findsOneWidget);
  });

  check('add station: back goes one step back and leaves from the first', (tester) async {
    navigator.push(MaterialPageRoute<void>(builder: (_) => const AddChargerPage()));
    await tester.pumpAndSettle();
    await tapText(tester, 'Home charger');
    await tapText(tester, 'Next');
    expect(find.text('Where is it?'), findsOneWidget);

    await back(tester);
    expect(find.text('What are you adding?'), findsOneWidget);

    await back(tester);
    expect(find.text('MAP'), findsOneWidget);
  });

  check('topping up from the booking summary closes the wallet', (tester) async {
    navigator.push(MaterialPageRoute<void>(builder: (_) => const WalletPage(returnAfterTopUp: true)));
    await tester.pumpAndSettle();

    for (final (label, text) in [
      ('Card number', '4242424242424242'),
      ('Name on card', 'Lina Test'),
      ('Expiry', '1230'),
      ('CVV', '123'),
      ('Amount in JOD', '5'),
    ]) {
      await tester.ensureVisible(field(label));
      await tester.enterText(field(label), text);
    }
    await tester.pumpAndSettle();
    await tapText(tester, 'Add to wallet');

    expect(find.byType(WalletPage), findsNothing);
    expect(find.text('MAP'), findsOneWidget);
  });
}
