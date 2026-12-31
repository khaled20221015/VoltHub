// Booking a bay from start to finish on the real station page, with a fake
// API in place of the network: pick a day, a bay, how long and a start time,
// read the summary, confirm, and land on My bookings with the new booking first.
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
import 'package:volthub/core/charger.dart';
import 'package:volthub/features/auth/widgets/status_banner.dart';
import 'package:volthub/features/booking/my_bookings_page.dart';
import 'package:volthub/features/booking/widgets/booking_card.dart';
import 'package:volthub/features/station/station_details_page.dart';
import 'package:volthub/features/station/widgets/bay_card.dart';
import 'package:volthub/features/station/widgets/booking_code_sheet.dart';
import 'package:volthub/theme/app_theme.dart';
import 'package:volthub/widgets/keypad_code_box.dart';

/// Al Olaya Hub as the fake API describes it. Bay 1 is free all day unless
/// [bookedByMe] is set; Bay 2 is free all day.
Map<String, dynamic> dayJson(String date, {bool bookedByMe = false}) => {
      'success': true,
      'message': 'ok',
      'data': {
        'chargerId': 6,
        'chargerName': 'Al Olaya Hub',
        'date': date,
        'opensAt': '00:00',
        'closesAt': '24:00',
        'isOpenAllDay': true,
        'serverNow': '2026-09-14T11:20:00',
        'slotMinutes': 15,
        'minMinutes': 15,
        'maxMinutes': 240,
        'maxDaysAhead': 7,
        'bookingFee': 0.5,
        'currency': 'JOD',
        'bays': [
          {
            'bayId': 1,
            'label': 'Bay 1',
            'speed': 'Slow',
            'powerKw': 7.4,
            'pricePerKWh': 0.85,
            'nowStatus': 'Available',
            'free': bookedByMe
                ? [
                    {'from': '00:00', 'to': '10:00'},
                    {'from': '11:00', 'to': '24:00'},
                  ]
                : [
                    {'from': '00:00', 'to': '24:00'},
                  ],
            'booked': bookedByMe
                ? [
                    {'from': '10:00', 'to': '11:00', 'mine': true},
                  ]
                : [],
          },
          {
            'bayId': 7,
            'label': 'Bay 2',
            'speed': 'Fast',
            'powerKw': 60.0,
            'pricePerKWh': 1.2,
            'nowStatus': 'Available',
            'free': [
              {'from': '00:00', 'to': '24:00'},
            ],
            'booked': [],
          },
        ],
      },
    };

final charger = Charger.fromJson({
  'id': 6,
  'name': 'Al Olaya Hub',
  'type': 'Station',
  'status': 'Available',
  'bays': [
    {'id': 1, 'label': 'Bay 1', 'speed': 'Slow', 'pricePerKWh': 0.85, 'powerKw': 7.4},
    {'id': 7, 'label': 'Bay 2', 'speed': 'Fast', 'pricePerKWh': 1.2, 'powerKw': 60},
  ],
});

/// What the fake API was asked, so a test can check what the page sent.
class FakeApi {
  /// When set, POST /api/bookings answers 409 with this message.
  String? refuseWith;

  /// When set, the booking comes back with this keypad code, the way it does
  /// at the station wired to the board.
  String? accessCode;

  bool booked = false;
  final requests = <http.Request>[];

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;

    if (path == '/api/wallet') {
      return _json({'success': true, 'data': {'balance': 44.2, 'currency': 'JOD', 'transactions': []}});
    }

    if (path == '/api/bookings/availability') {
      final date = request.url.queryParameters['date'] ?? '2026-09-14';
      return _json(dayJson(date, bookedByMe: booked && date == '2026-09-15'));
    }

    if (path == '/api/bookings/mine') {
      // The API's own order: the new booking is not the first one.
      return _json({
        'success': true,
        'data': [
          for (final id in [5, 11])
            {
              'id': id,
              'chargerName': 'Al Olaya Hub',
              'bayId': 1,
              'bayLabel': 'Bay 1',
              'startAt': '2026-09-15T10:00:00',
              'endAt': '2026-09-15T11:00:00',
              'currency': 'JOD',
              'status': 'Confirmed',
            },
        ],
      });
    }

    if (path == '/api/bookings' && request.method == 'POST') {
      if (refuseWith != null) {
        return _json({'success': false, 'message': refuseWith}, status: 409);
      }

      booked = true;
      final body = jsonDecode(request.body) as Map<String, dynamic>;

      return _json({
        'success': true,
        'message': 'Booked.',
        'data': {
          'id': 11,
          'chargerName': 'Al Olaya Hub',
          'bayId': body['bayId'],
          'bayLabel': 'Bay 1',
          'startAt': body['startAt'],
          'endAt': body['endAt'],
          'estimatedCost': 6.29,
          'bookingFee': 0.5,
          'totalCharged': 6.79,
          'currency': 'JOD',
          'status': 'Confirmed',
          'walletBalanceAfter': 37.41,
          'accessCode': accessCode,
        },
      }, status: 201);
    }

    return _json({'success': false, 'message': 'Not in the fake API: $path'}, status: 404);
  }

  static http.Response _json(Map<String, dynamic> body, {int status = 200}) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
}

/// The page's own up-and-down list, not the sideways row of days.
final pageScroll = find
    .byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down)
    .first;

/// Scrolls the page until [text] is built and on screen, then taps it.
Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);

  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 300, scrollable: pageScroll);
  }

  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Future<void> pickTomorrowBay1TenOClock(WidgetTester tester) async {
  await tapText(tester, 'Tomorrow');

  await tester.tap(find.widgetWithText(BayCard, 'Bay 1 · Slow · 7.4 kW'));
  await tester.pumpAndSettle();

  // One hour is picked already; the start is not.
  expect(find.text('Pick a start time'), findsOneWidget);

  await tapText(tester, '10:00');
  expect(find.text('10:00 – 11:00 · 1 h'), findsOneWidget);
}

void main() {
  // A phone-sized screen, so the page scrolls the way it does on a phone.
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(1080, 2340);
    binding.platformDispatcher.views.first.devicePixelRatio = 3;
  });

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize();
    binding.platformDispatcher.views.first.resetDevicePixelRatio();
  });

  final api = FakeApi();

  testWidgets('pick, read the summary, confirm, and land on My bookings', (tester) async {
    await http.runWithClient(() async {
      ApiClient.instance.session = const Session(
        accessToken: 'test',
        refreshToken: '',
        user: SessionUser(id: 2, userName: 'khaled', email: '', fullName: 'Khaled', roles: ['EV Driver']),
      );

      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: StationDetailsPage(charger: charger)));
      await tester.pumpAndSettle();

      // Rule 2 and 3: both bays, what they are doing now, and when they are free.
      expect(find.text('2 of 2'), findsOneWidget);
      expect(find.text('Available now'), findsNWidgets(2));

      await pickTomorrowBay1TenOClock(tester);

      // Rule 10: the summary before anything is sent.
      await tapText(tester, 'Review');
      expect(find.text('Confirm your booking'), findsOneWidget);
      for (final value in ['Al Olaya Hub', 'Bay 1 · Slow · 7.4 kW', 'Tue 15 Sep 2026', '10:00', '11:00', '1 h', '6.79 JOD']) {
        expect(find.descendant(of: find.byType(BottomSheet), matching: find.text(value)), findsOneWidget, reason: value);
      }
      expect(api.requests.where((r) => r.method == 'POST'), isEmpty);

      await tapText(tester, 'Confirm booking');

      // What went to the API: the bay, and the station's wall clock times.
      final post = api.requests.singleWhere((r) => r.method == 'POST');
      final sent = jsonDecode(post.body) as Map<String, dynamic>;
      expect(sent['bayId'], 1);
      expect(sent['startAt'], startsWith('2026-09-15T10:00:00'));
      expect(sent['endAt'], startsWith('2026-09-15T11:00:00'));

      // Rule 11: My bookings opens by itself, says so, and has the new booking first.
      expect(find.byType(MyBookingsPage), findsOneWidget);
      expect(find.byType(StationDetailsPage), findsNothing);
      expect(find.text('Booking confirmed: Bay 1, Tue 15 Sep 2026, 10:00 – 11:00'), findsOneWidget);

      final cards = tester.widgetList<BookingCard>(find.byType(BookingCard)).toList();
      expect(cards.map((card) => card.booking.id), [11, 5]);
      expect(cards.map((card) => card.isNew), [true, false]);
    }, () => MockClient(api.handle));
  });

  testWidgets('when the API refuses, the reason is shown and the day is loaded again', (tester) async {
    api
      ..requests.clear()
      ..booked = false
      ..refuseWith = 'Bay 1 at Al Olaya Hub is already booked for part of that time. Pick another slot.';

    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: StationDetailsPage(charger: charger)));
      await tester.pumpAndSettle();

      await pickTomorrowBay1TenOClock(tester);
      await tapText(tester, 'Review');
      await tapText(tester, 'Confirm booking');

      await tester.scrollUntilVisible(find.byType(StatusBanner), -300, scrollable: pageScroll);
      expect(find.text(api.refuseWith!), findsOneWidget);
      expect(find.textContaining('Booking confirmed'), findsNothing);

      final loads = api.requests.where((r) => r.url.path == '/api/bookings/availability').length;
      expect(loads, greaterThanOrEqualTo(3), reason: 'first load, Tomorrow, and again after the refusal');
    }, () => MockClient(api.handle));
  });

  testWidgets('at a station with a keypad, the code comes in a sheet that stays until closed', (tester) async {
    api
      ..requests.clear()
      ..booked = false
      ..refuseWith = null
      ..accessCode = '482913';

    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: StationDetailsPage(charger: charger)));
      await tester.pumpAndSettle();

      await pickTomorrowBay1TenOClock(tester);
      await tapText(tester, 'Review');
      await tapText(tester, 'Confirm booking');

      // The sheet with the code comes before My bookings.
      expect(find.byType(MyBookingsPage), findsNothing);
      expect(find.byType(BookingCodeSheet), findsOneWidget);
      expect(find.text('Booking confirmed'), findsOneWidget);
      expect(find.textContaining('Booking confirmed:'), findsNothing);
      expect(find.text('Al Olaya Hub · Bay 1'), findsOneWidget);
      expect(find.text('Tue 15 Sep 2026 · 10:00 – 11:00'), findsOneWidget);
      expect(tester.widget<KeypadCodeBox>(find.byType(KeypadCodeBox)).code, '482913');
      expect(find.textContaining('It switches on Bay 1 only, from 10:00 to 11:00.'), findsOneWidget);

      // It does not go away by itself.
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.byType(BookingCodeSheet), findsOneWidget);

      await tester.tap(find.text('Go to my bookings'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingCodeSheet), findsNothing);
      expect(find.byType(MyBookingsPage), findsOneWidget);
    }, () => MockClient(api.handle));
  });
}
