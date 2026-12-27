// The live charging screen, with a fake API in place of the network.
//
// What matters here is the behaviour around the charger being unplugged, which
// is the part with moving pieces:
//
//   - the meters and the battery read from what the API says;
//   - the cable coming out puts the question up, once;
//   - plugging it back in takes the question away without the driver touching
//     anything, because the API stops asking and the page follows;
//   - answering "no" ends the session and the receipt replaces the meters.
//
// This file has to stay on its own: ApiClient is created once per test file,
// and here it must be created inside http.runWithClient so it talks to the
// fake API below instead of the real one.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:volthub/core/api_client.dart';
import 'package:volthub/features/charging/charging_details_page.dart';
import 'package:volthub/features/charging/widgets/battery_full_dialog.dart';
import 'package:volthub/features/charging/widgets/battery_gauge.dart';
import 'package:volthub/features/charging/widgets/disconnected_dialog.dart';
import 'package:volthub/features/charging/widgets/session_receipt.dart';
import 'package:volthub/theme/app_theme.dart';

/// One answer from GET /api/bookings/7/charging.
///
/// 60 minutes booked on a 7.4 kW bay at 0.25 JOD/kWh: 7.40 kWh for 1.85 JOD
/// plus the 0.50 fee. [chargedSeconds] is the meter: the seconds power was
/// really going into the car.
Map<String, dynamic> sessionJson({
  int chargedSeconds = 120,
  bool isCharging = true,
  bool awaitingDecision = false,
  bool isLive = true,
  String status = 'Confirmed',
  String? endedAt,
  int usedMinutes = 0,
  double usedCost = 0,
  double refundAmount = 0,
  double? walletBalanceAfter,
  bool batteryFull = false,
}) {
  final energy = double.parse((7.4 * (chargedSeconds / 3600)).toStringAsFixed(3));

  return {
    'success': true,
    'message': 'ok',
    'data': {
      'bookingId': 7,
      'chargerName': 'Arduino Demo',
      'bayLabel': 'Bay 1',
      'led': 'Bay 1',
      'powerKw': 7.4,
      'pricePerKWh': 0.25,
      'currency': 'JOD',
      'startAt': '2026-09-20T16:00:00',
      'endAt': '2026-09-20T17:00:00',
      'serverNow': '2026-09-20T16:02:00',
      'status': status,
      'isLive': isLive,
      'isRunning': isLive,
      'isMetered': true,
      'isCharging': isCharging,
      'chargedSeconds': chargedSeconds,
      'energyKWh': energy,
      'spent': (energy * 0.25 * 100).round() / 100,
      'billableMinutes': (chargedSeconds / 60).ceil(),
      'durationMinutes': 60,
      'estimatedEnergyKWh': 7.4,
      'estimatedCost': 1.85,
      'bookingFee': 0.5,
      'totalCharged': 2.35,
      'refundIfEndedNow': 1.82,
      'awaitingDecision': awaitingDecision,
      'disconnectedAt': awaitingDecision ? '2026-09-20T16:02:00' : null,
      'message': batteryFull
          ? 'The battery is full. Charging has stopped.'
          : awaitingDecision
              ? 'The charger was unplugged from the car. Charging is paused.'
              : isCharging
                  ? 'Charging in progress.'
                  : 'You ended this session.',
      'batteryPercent': (chargedSeconds * 100 / 300).clamp(0, 100).toInt(),
      'batteryFullSeconds': 300,
      'boardOnline': true,
      'endedAt': endedAt,
      'batteryFull': batteryFull,
      'cancelledAt': null,
      'usedMinutes': usedMinutes,
      'usedCost': usedCost,
      'refundAmount': refundAmount,
      'settledAt': endedAt,
      'walletBalanceAfter': walletBalanceAfter,
    },
  };
}

/// What the fake API answers, swapped by each test.
///
/// It has to be one client for the whole file: ApiClient builds its inner
/// http.Client the first time anything touches it, and that happens inside the
/// first test's runWithClient. A second MockClient made later would simply
/// never be used, and every test after the first would quietly get the first
/// one's answers.
late Future<http.Response> Function(http.Request request) _answer;

final _client = MockClient((request) => _answer(request));

/// Pumps the page with [answers] served in turn to GET .../charging, the last
/// one repeating once they run out. Ending the session answers from [ending].
Future<void> pumpPage(
  WidgetTester tester, {
  required List<Map<String, dynamic>> answers,
  Map<String, dynamic>? ending,
  List<String>? calls,
}) async {
  var next = 0;

  _answer = (request) async {
    calls?.add('${request.method} ${request.url.path}');

    Map<String, dynamic> body;

    if (request.url.path.endsWith('/charging/end')) {
      body = ending ?? answers.last;
    } else if (request.url.path.endsWith('/charging/continue')) {
      body = answers.last;
    } else {
      body = answers[next < answers.length - 1 ? next++ : answers.length - 1];
    }

    return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
  };

  // Tall enough for the whole page, so nothing has to be scrolled into view
  // before it can be tapped.
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await http.runWithClient(() async {
    ApiClient.instance.session = null;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const ChargingDetailsPage(bookingId: 7),
      ),
    );

    await tester.pump();
    await settle(tester);
  }, () => _client);
}

/// Pumps a stretch of short frames: enough for the API answer to arrive and
/// for a dialog to come in, and short enough not to reach the page's own two
/// second poll. pumpAndSettle cannot be used here, because the page keeps a
/// timer running on purpose and so never goes quiet.
///
/// 24 frames is 600 ms of fake time, well inside the 2 s poll. It used to be
/// 12, which was enough on a quiet machine but not when the whole suite runs
/// at once and the files compete for the CPU, so this test would fail every
/// now and then for no reason. Room to spare costs nothing here.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 24; i++) {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

/// Unmounts the page so its two timers are cancelled and the test can end.
Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  testWidgets('shows the battery and both meters while charging', (tester) async {
    await pumpPage(tester, answers: [sessionJson(chargedSeconds: 120)]);

    expect(find.text('Arduino Demo'), findsOneWidget);
    expect(find.byType(BatteryGauge), findsOneWidget);

    // 7.4 kW for 2 minutes is 0.247 kWh, which at 0.25 JOD/kWh is 0.06 JOD.
    expect(find.text('0.247 kWh'), findsOneWidget);
    expect(find.text('0.06 JOD'), findsOneWidget);

    expect(find.text('Charging in progress.'), findsOneWidget);
    expect(find.text('End charging'), findsOneWidget);

    await close(tester);
  });

  testWidgets('the charger coming out puts the question up', (tester) async {
    await pumpPage(tester, answers: [
      sessionJson(chargedSeconds: 120, isCharging: false, awaitingDecision: true),
    ]);

    await settle(tester);

    expect(find.byType(DisconnectedDialog), findsOneWidget);
    expect(find.text('Charger disconnected'), findsOneWidget);
    expect(find.text('Keep charging'), findsOneWidget);
    expect(find.text('End session'), findsOneWidget);

    await close(tester);
  });

  testWidgets('plugging it back in takes the question away by itself', (tester) async {
    // Unplugged on the first answer, charging again on the next poll: the
    // driver never touched anything, and the question should be gone.
    await pumpPage(tester, answers: [
      sessionJson(chargedSeconds: 120, isCharging: false, awaitingDecision: true),
      sessionJson(chargedSeconds: 130),
    ]);

    await settle(tester);
    expect(find.byType(DisconnectedDialog), findsOneWidget);

    // The next poll, two seconds later, says charging again.
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);

    expect(find.byType(DisconnectedDialog), findsNothing);
    expect(find.text('Charging in progress.'), findsOneWidget);

    await close(tester);
  });

  testWidgets('answering "no" ends the session and shows the receipt', (tester) async {
    final calls = <String>[];

    await pumpPage(
      tester,
      calls: calls,
      answers: [sessionJson(chargedSeconds: 120, isCharging: false, awaitingDecision: true)],
      ending: sessionJson(
        chargedSeconds: 120,
        isCharging: false,
        isLive: false,
        status: 'Completed',
        endedAt: '2026-09-20T16:02:00',
        usedMinutes: 2,
        usedCost: 0.06,
        refundAmount: 1.79,
        walletBalanceAfter: 8.44,
      ),
    );

    await settle(tester);
    await tester.tap(find.text('End session'));
    await settle(tester);

    expect(calls, contains('POST /api/bookings/7/charging/end'));

    expect(find.byType(SessionReceipt), findsOneWidget);
    expect(find.text('Session ended'), findsOneWidget);
    expect(find.text('2 min of 60'), findsOneWidget);
    expect(find.text('1.79 JOD'), findsOneWidget);

    // Nothing is left to stop or to ask about.
    expect(find.text('End charging'), findsNothing);

    await close(tester);
  });

  testWidgets('a full battery tells the driver and shows the receipt', (tester) async {
    // Nobody pressed anything: the API stopped the session itself the moment
    // the meter reached a full battery, and the page finds out on its next poll.
    await pumpPage(tester, answers: [
      sessionJson(chargedSeconds: 60),
      sessionJson(
        chargedSeconds: 300,
        isCharging: false,
        isLive: false,
        status: 'Completed',
        endedAt: '2026-09-20T16:05:00',
        batteryFull: true,
        usedMinutes: 5,
        usedCost: 0.15,
        refundAmount: 1.70,
        walletBalanceAfter: 9.20,
      ),
    ]);

    expect(find.byType(BatteryFullDialog), findsNothing);

    // The next poll, two seconds later, says the car is full.
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);

    expect(find.byType(BatteryFullDialog), findsOneWidget);
    expect(find.textContaining('fully charged'), findsOneWidget);

    // Twice on purpose: the notice on top, and the receipt already behind it.
    expect(find.text('Battery full'), findsNWidgets(2));

    await tester.tap(find.text('Done'));
    await settle(tester);

    // The receipt is underneath, and there is nothing left to stop.
    expect(find.byType(SessionReceipt), findsOneWidget);
    expect(find.text('5 min of 60'), findsOneWidget);
    expect(find.text('End charging'), findsNothing);

    await close(tester);
  });

  testWidgets('the full battery notice is only shown once', (tester) async {
    await pumpPage(tester, answers: [
      sessionJson(
        chargedSeconds: 300,
        isCharging: false,
        isLive: false,
        status: 'Completed',
        endedAt: '2026-09-20T16:05:00',
        batteryFull: true,
        usedMinutes: 5,
        usedCost: 0.15,
        refundAmount: 1.70,
      ),
    ]);

    await settle(tester);
    expect(find.byType(BatteryFullDialog), findsOneWidget);

    await tester.tap(find.text('Done'));
    await settle(tester);

    // Several polls later it must not come back and sit on the receipt.
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);

    expect(find.byType(BatteryFullDialog), findsNothing);
    expect(find.byType(SessionReceipt), findsOneWidget);

    await close(tester);
  });

  testWidgets('End charging asks first, then ends', (tester) async {
    final calls = <String>[];

    await pumpPage(
      tester,
      calls: calls,
      answers: [sessionJson(chargedSeconds: 120)],
      ending: sessionJson(
        chargedSeconds: 120,
        isCharging: false,
        isLive: false,
        status: 'Completed',
        endedAt: '2026-09-20T16:02:00',
        usedMinutes: 2,
        usedCost: 0.06,
        refundAmount: 1.79,
        walletBalanceAfter: 8.44,
      ),
    );

    await tester.tap(find.text('End charging'));
    await settle(tester);

    expect(find.text('End charging?'), findsOneWidget);

    // Backing out changes nothing.
    await tester.tap(find.text('Keep charging'));
    await settle(tester);

    expect(calls.any((call) => call.endsWith('/charging/end')), isFalse);
    expect(find.byType(SessionReceipt), findsNothing);

    await close(tester);
  });

  // Seen on the real board on 2026-12-20: ending took about ten seconds, a poll
  // sent in the meantime came back after the "ended" answer, and its old live
  // reading put the paused meters back over the receipt for good.
  testWidgets('a late poll does not take the receipt away', (tester) async {
    await pumpPage(tester, answers: [sessionJson(chargedSeconds: 120)]);

    final late = Completer<http.Response>();
    final ended = sessionJson(
      chargedSeconds: 120,
      isCharging: false,
      isLive: false,
      status: 'Completed',
      endedAt: '2026-09-20T16:02:00',
      usedMinutes: 2,
      usedCost: 0.06,
      refundAmount: 1.79,
      walletBalanceAfter: 8.44,
    );

    _answer = (request) async {
      if (request.url.path.endsWith('/charging/end')) {
        return http.Response(jsonEncode(ended), 200, headers: {'content-type': 'application/json'});
      }
      return late.future;
    };

    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.text('End charging'));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('End charging')));
    await settle(tester);

    expect(find.byType(SessionReceipt), findsOneWidget);

    late.complete(http.Response(
      jsonEncode(sessionJson(chargedSeconds: 120, isCharging: false, awaitingDecision: true)),
      200,
      headers: {'content-type': 'application/json'},
    ));
    await settle(tester);

    expect(find.byType(SessionReceipt), findsOneWidget);
    expect(find.text('End charging'), findsNothing);

    await close(tester);
  });
}
