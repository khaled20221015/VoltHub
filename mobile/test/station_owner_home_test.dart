// The Station Owner's home screen with a fake API: "Dashboard" appears right
// under "Earnings" only when the API says the owner runs enough places.
//
// This file has to stay on its own: ApiClient is created once per test file,
// and here it must be created inside http.runWithClient so it talks to the
// fake API below.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:volthub/core/api_client.dart';
import 'package:volthub/features/station_owner/station_owner_home_page.dart';
import 'package:volthub/theme/app_theme.dart';

/// Answers GET /api/owner/status with [unlocked] as the dashboard rule.
class FakeOwnerApi {
  bool unlocked = true;

  Future<http.Response> handle(http.Request request) async {
    if (request.url.path == '/api/owner/status') {
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'ok',
          'data': {
            'serverNow': '2026-09-14T13:00:00',
            'approvedPlaces': unlocked ? 7 : 3,
            'dashboardMinPlaces': 5,
            'dashboardUnlocked': unlocked,
            'places': [],
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    return http.Response(jsonEncode({'success': false, 'message': 'not faked'}), 404);
  }
}

void main() {
  final api = FakeOwnerApi();

  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2340);
    view.devicePixelRatio = 3;
  });

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const StationOwnerHomePage()));
    await tester.pumpAndSettle();
  }

  testWidgets('an owner with 5 or more places gets Dashboard, right under Earnings', (tester) async {
    await http.runWithClient(() async {
      ApiClient.instance.session = const Session(
        accessToken: 'test',
        refreshToken: '',
        user: SessionUser(id: 3, userName: 'sara', email: '', fullName: 'Sara Owner', roles: ['Station Owner']),
      );

      api.unlocked = true;
      await pumpHome(tester);

      expect(find.text('My station status'), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);

      final earnings = tester.getTopLeft(find.text('Earnings')).dy;
      final dashboard = tester.getTopLeft(find.text('Dashboard')).dy;
      expect(dashboard, greaterThan(earnings));
    }, () => MockClient(api.handle));
  });

  testWidgets('an owner with fewer places does not see it', (tester) async {
    await http.runWithClient(() async {
      api.unlocked = false;
      await pumpHome(tester);

      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Dashboard'), findsNothing);
    }, () => MockClient(api.handle));
  });
}
