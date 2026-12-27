// Rating after charging, through the real pages, against a fake API:
//   the Station Owner rates a driver on "Rate drivers",
//   the EV Driver rates a station from "My bookings".
//
// This file has to stay on its own: ApiClient is created once per test file,
// and here it must be created inside http.runWithClient so it talks to the
// fake API below. One MockClient serves every test in the file.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:volthub/core/api_client.dart';
import 'package:volthub/features/booking/my_bookings_page.dart';
import 'package:volthub/features/station_owner/sessions/rate_drivers_page.dart';
import 'package:volthub/theme/app_theme.dart';

class FakeRatingApi {
  /// The last body POSTed to a rating endpoint.
  Map<String, dynamic>? sent;

  /// When true the owner's rating is refused as already given.
  bool refuse = false;

  /// What the driver gave the station, once they have.
  Map<String, dynamic>? stationRating;

  http.Response ok(Object? data) => http.Response(
        jsonEncode({'success': true, 'message': 'ok', 'data': data}),
        200,
        headers: {'content-type': 'application/json'},
      );

  Map<String, dynamic> rating(int bookingId, String target, Map<String, dynamic> body) => {
        'id': 77,
        'bookingId': bookingId,
        'target': target,
        'stars': body['stars'],
        'comment': body['comment'],
        'authorName': 'Tester',
        'chargerName': 'Abdali Hub',
        'createdAtUtc': '2026-12-14T12:00:00Z',
      };

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;

    if (request.method == 'GET' && path == '/api/owner/sessions') {
      return ok([
        {
          'bookingId': 7,
          'chargerName': 'Abdali Hub',
          'bayLabel': 'Bay 2',
          'startAt': '2026-12-14T10:00:00',
          'endAt': '2026-12-14T11:00:00',
          'usedMinutes': 45,
          'earned': 3.3,
          'currency': 'JOD',
          'driverName': 'Omar Haddad',
          'driverAverage': 4.2,
          'driverRatingCount': 12,
          'canRate': true,
          'myRating': null,
        },
        {
          'bookingId': 8,
          'chargerName': 'Abdali Hub',
          'bayLabel': 'Bay 1',
          'startAt': '2026-12-13T09:00:00',
          'endAt': '2026-12-13T10:00:00',
          'usedMinutes': 60,
          'earned': 4.0,
          'currency': 'JOD',
          'driverName': 'Lina Saleh',
          'driverAverage': null,
          'driverRatingCount': 0,
          'canRate': false,
          'myRating': {'id': 5, 'bookingId': 8, 'target': 'Driver', 'stars': 5, 'comment': 'Perfect.'},
        },
      ]);
    }

    if (request.method == 'POST' && path == '/api/owner/sessions/7/rating') {
      sent = jsonDecode(request.body) as Map<String, dynamic>;

      if (refuse) {
        return http.Response(
          jsonEncode({'success': false, 'message': 'You have already rated the driver of this session.'}),
          409,
        );
      }

      return ok(rating(7, 'Driver', sent!));
    }

    if (request.method == 'GET' && path == '/api/bookings/mine') {
      return ok([
        {
          'id': 9,
          'chargerName': 'Abdali Hub',
          'bayLabel': 'Bay 1',
          'speed': 'Fast',
          'startAt': '2026-12-14T10:00:00',
          'endAt': '2026-12-14T11:00:00',
          'estimatedCost': 4.0,
          'bookingFee': 0.5,
          'totalCharged': 4.5,
          'currency': 'JOD',
          'status': 'Completed',
          'usedMinutes': 45,
          'usedCost': 3.0,
          'canRate': stationRating == null,
          'myRating': stationRating,
        },
      ]);
    }

    if (request.method == 'POST' && path == '/api/bookings/9/rating') {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      stationRating = rating(9, 'Station', sent!);

      return ok(stationRating);
    }

    return http.Response(jsonEncode({'success': false, 'message': 'not faked: $path'}), 404);
  }
}

void main() {
  final api = FakeRatingApi();
  final client = MockClient(api.handle);

  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2340);
    view.devicePixelRatio = 3;

    api
      ..sent = null
      ..refuse = false
      ..stationRating = null;
  });

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  Future<void> signIn(String role) async {
    ApiClient.instance.session = Session(
      accessToken: 'test',
      refreshToken: '',
      user: SessionUser(id: 3, userName: 'tester', email: '', fullName: 'Tester', roles: [role]),
    );
  }

  testWidgets('owner: only finished sessions to rate, stars required, then the card shows the rating',
      (tester) async {
    await http.runWithClient(() async {
      await signIn('Station Owner');

      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const RateDriversPage()));
      await tester.pumpAndSettle();

      // "To rate" is picked first: the one already rated is not in it.
      expect(find.text('To rate (1)'), findsOneWidget);
      expect(find.text('Omar Haddad'), findsOneWidget);
      expect(find.text('4.2 (12)'), findsOneWidget);
      expect(find.text('Lina Saleh'), findsNothing);

      await tester.tap(find.text('Rate the driver'));
      await tester.pumpAndSettle();
      expect(find.text('Rate Omar Haddad'), findsOneWidget);

      // Sending with no stars is stopped on the phone, before any request.
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();
      expect(find.text('Pick from 1 to 5 stars first.'), findsOneWidget);
      expect(api.sent, isNull);

      await tester.tap(find.byKey(const ValueKey('star-2')));
      await tester.pump();
      expect(find.text('Bad'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('rating-comment')), 'Left the cable on the floor again.');
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();

      expect(api.sent, {'stars': 2, 'comment': 'Left the cable on the floor again.'});

      // The sheet closed and the same card now shows the rating.
      expect(find.text('Send rating'), findsNothing);
      expect(find.text('Rate the driver'), findsNothing);
      expect(find.text('You rated the driver'), findsOneWidget);
      expect(find.text('“Left the cable on the floor again.”'), findsOneWidget);
      expect(find.text('Thanks! Your rating of Omar Haddad was saved.'), findsOneWidget);

      // "All" also lists the one rated earlier.
      await tester.tap(find.text('All (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Lina Saleh'), findsOneWidget);
      expect(find.text('New driver'), findsOneWidget);
      expect(find.text('“Perfect.”'), findsOneWidget);
    }, () => client);
  });

  testWidgets('owner: when the API refuses, the message stays on the sheet', (tester) async {
    await http.runWithClient(() async {
      await signIn('Station Owner');
      api.refuse = true;

      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const RateDriversPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rate the driver'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('star-4')));
      await tester.pump();
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();

      expect(find.text('You have already rated the driver of this session.'), findsOneWidget);
      expect(find.text('Send rating'), findsOneWidget);
    }, () => client);
  });

  testWidgets('driver: rates the station from My bookings, and the card shows it after', (tester) async {
    await http.runWithClient(() async {
      await signIn('EV Driver');

      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const MyBookingsPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rate this station'));
      await tester.pumpAndSettle();
      expect(find.text('Rate Abdali Hub'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('star-5')));
      await tester.pump();
      expect(find.text('Excellent'), findsOneWidget);

      // The comment is optional.
      await tester.tap(find.text('Send rating'));
      await tester.pumpAndSettle();

      expect(api.sent, {'stars': 5});
      expect(find.text('Rate this station'), findsNothing);
      expect(find.text('Your rating'), findsOneWidget);
      expect(find.text('Thanks! Your rating of Abdali Hub was saved.'), findsOneWidget);

      // Leave the page so its refresh timer is cancelled before the test ends.
      await tester.pumpWidget(const SizedBox());
    }, () => client);
  });
}
