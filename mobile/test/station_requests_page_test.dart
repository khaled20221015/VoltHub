// The administrator's queue with a fake API in place of the network. A station
// is approved or turned down with a plain yes or no: nothing asks for a reason,
// and nothing but "approve" is sent.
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
import 'package:volthub/features/admin/station_requests_page.dart';
import 'package:volthub/theme/app_theme.dart';

/// One station waiting, as GET /api/chargers/pending sends it.
Map<String, dynamic> pendingJson() => {
      'id': 21,
      'name': 'New Station',
      'type': 'Station',
      'status': 'Available',
      'approval': 'Pending',
      'ownerName': 'Salem Zaid',
      'submittedAt': '2026-09-15T09:30:00',
      'latitude': 31.95,
      'longitude': 35.91,
      'bays': [
        {'id': 30, 'label': 'Bay 1', 'speed': 'Fast', 'pricePerKWh': 1.2, 'powerKw': 60},
      ],
    };

/// What the fake API was asked, so a test can check what the page sent.
class FakeApi {
  bool decided = false;
  final reviews = <http.Request>[];

  void reset() {
    decided = false;
    reviews.clear();
  }

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;

    if (path == '/api/chargers/pending') {
      return _json({'success': true, 'data': decided ? [] : [pendingJson()]});
    }

    if (path == '/api/chargers/21/review' && request.method == 'POST') {
      reviews.add(request);
      decided = true;

      return _json({
        'success': true,
        'message': 'New Station was turned down.',
        'data': {...pendingJson(), 'approval': 'Rejected'},
      });
    }

    return _json({'success': false, 'message': 'Not in the fake API: $path'}, status: 404);
  }

  static http.Response _json(Map<String, dynamic> body, {int status = 200}) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
}

const admin = Session(
  accessToken: 'test',
  refreshToken: '',
  user: SessionUser(
    id: 1,
    userName: 'admin',
    email: '',
    fullName: 'Administrator',
    roles: ['Administrator'],
  ),
);

/// Opens the queue, taps the waiting station, then "Turn down" on its sheet.
Future<void> pressTurnDown(WidgetTester tester) async {
  ApiClient.instance.session = admin;

  await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const StationRequestsPage()));
  await tester.pumpAndSettle();

  await tester.tap(find.text('New Station'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Turn down'));
  await tester.pumpAndSettle();
}

void main() {
  // A phone-sized screen, like the other page tests.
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

  testWidgets('turning a station down asks yes or no and sends no reason', (tester) async {
    await http.runWithClient(() async {
      api.reset();

      await pressTurnDown(tester);

      // A question, not a form: there is nowhere to type a reason.
      expect(find.text('Turn it down?'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(api.reviews, isEmpty);

      await tester.tap(find.text('Turn it down'));
      await tester.pumpAndSettle();

      expect(api.reviews, hasLength(1));
      expect(jsonDecode(api.reviews.single.body), {'approve': false});

      expect(find.text('New Station was turned down.'), findsOneWidget);
      expect(find.text('Nothing waiting'), findsOneWidget);
    }, () => MockClient(api.handle));
  });

  testWidgets('Cancel decides nothing and the station keeps waiting', (tester) async {
    await http.runWithClient(() async {
      api.reset();

      await pressTurnDown(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(api.reviews, isEmpty);
      expect(find.text('New Station'), findsOneWidget);
    }, () => MockClient(api.handle));
  });
}
