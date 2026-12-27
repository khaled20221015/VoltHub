// The EV Driver's spending screen, with a fake API in place of the network.
//
// What matters here:
//
//   - the three numbers show as the API sent them;
//   - tapping a tile changes which days the chart draws, without asking the
//     API again;
//   - tapping a column reads that day out;
//   - a driver who has never charged gets a sentence, not an empty chart.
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
import 'package:volthub/core/spending.dart';
import 'package:volthub/features/ev_driver/spending/spending_page.dart';
import 'package:volthub/features/ev_driver/spending/widgets/daily_spend_chart.dart';
import 'package:volthub/features/ev_driver/spending/widgets/station_spend_list.dart';
import 'package:volthub/theme/app_theme.dart';

/// 14 days up to Sunday 20 Sep 2026, with the month starting on the 1st.
///
/// Only three days have anything on them, so it is easy to say what each
/// number must be:
///
///   10 Sep  20.00   (outside this week)
///   19 Sep  30.00   (Saturday, the first day of this week)
///   20 Sep  10.00   (today)
///
/// today = 10, this week = 40, this month = 60.
Map<String, dynamic> spendingJson({bool empty = false}) {
  final days = <Map<String, dynamic>>[];

  for (var day = 7; day <= 20; day++) {
    final spent = empty
        ? 0.0
        : day == 10
            ? 20.0
            : day == 19
                ? 30.0
                : day == 20
                    ? 10.0
                    : 0.0;

    days.add({
      'date': '2026-09-${day.toString().padLeft(2, '0')}',
      'spent': spent,
      'charging': spent == 0 ? 0.0 : spent - 0.5,
      'fees': spent == 0 ? 0.0 : 0.5,
      'sessions': spent == 0 ? 0 : 1,
      'energyKWh': spent == 0 ? 0.0 : 11.0,
    });
  }

  return {
    'success': true,
    'message': 'ok',
    'data': {
      'currency': 'JOD',
      'today': empty ? 0.0 : 10.0,
      'thisWeek': empty ? 0.0 : 40.0,
      'thisMonth': empty ? 0.0 : 60.0,
      'weekStart': '2026-09-19',
      'monthStart': '2026-09-01',
      'days': days,
      'stations': empty
          ? []
          : [
              {'chargerId': 20, 'name': 'Arduino Demo', 'spent': 40.0, 'sessions': 2},
              {'chargerId': 6, 'name': 'Al Olaya Hub', 'spent': 20.0, 'sessions': 1},
            ],
      'monthCharging': empty ? 0.0 : 58.5,
      'monthFees': empty ? 0.0 : 1.5,
      'monthRefunded': empty ? 0.0 : 4.25,
      'monthSessions': empty ? 0 : 3,
      'monthEnergyKWh': empty ? 0.0 : 33.0,
    },
  };
}

/// One client for the whole file: ApiClient builds its inner http.Client the
/// first time anything touches it, inside the first test's runWithClient, so a
/// second MockClient made later would simply never be used.
late Future<http.Response> Function(http.Request request) _answer;

final _client = MockClient((request) => _answer(request));

Future<void> pumpPage(WidgetTester tester, {bool empty = false, List<String>? calls}) async {
  _answer = (request) async {
    calls?.add('${request.method} ${request.url.path}');

    return http.Response(jsonEncode(spendingJson(empty: empty)), 200,
        headers: {'content-type': 'application/json'});
  };

  tester.view.physicalSize = const Size(1000, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await http.runWithClient(() async {
    ApiClient.instance.session = null;

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SpendingPage()),
    );

    await tester.pumpAndSettle();
  }, () => _client);
}

void main() {
  testWidgets('shows today, this week and this month as the API sent them', (tester) async {
    await pumpPage(tester);

    expect(find.text('215.08'), findsNothing);
    expect(find.text('10.00'), findsOneWidget);
    expect(find.text('40.00'), findsOneWidget);
    expect(find.text('60.00'), findsOneWidget);

    expect(find.byType(DailySpendChart), findsOneWidget);
    expect(find.byType(StationSpendList), findsOneWidget);
  });

  testWidgets('starts on the month, and names the biggest day in it', (tester) async {
    await pumpPage(tester);

    expect(find.text('THIS MONTH, FROM 1 SEP 2026'), findsOneWidget);

    // 19 Sep is the biggest of the three days with anything on them.
    expect(find.textContaining('Most spent: 19 Sep 2026'), findsOneWidget);
    expect(find.textContaining('30.00 JOD from 1 booking'), findsOneWidget);
  });

  testWidgets('tapping a tile changes the chart without asking the API again', (tester) async {
    final calls = <String>[];
    await pumpPage(tester, calls: calls);

    expect(calls.length, 1);

    await tester.tap(find.text('THIS WEEK'));
    await tester.pumpAndSettle();

    expect(find.text('THIS WEEK, FROM 19 SEP 2026'), findsOneWidget);

    await tester.tap(find.text('TODAY'));
    await tester.pumpAndSettle();

    expect(find.text('THE LAST 7 DAYS'), findsOneWidget);

    // Everything came out of the one answer already in hand.
    expect(calls.length, 1);
  });

  testWidgets('tapping a column reads that day out', (tester) async {
    await pumpPage(tester);

    // The week is two columns wide, so the halves are easy to hit.
    await tester.tap(find.text('THIS WEEK'));
    await tester.pumpAndSettle();

    final chart = tester.getRect(find.byType(DailySpendChart));

    // The right hand column is today, 20 Sep.
    await tester.tapAt(Offset(chart.right - chart.width * 0.2, chart.center.dy));
    await tester.pumpAndSettle();

    expect(find.textContaining('20 Sep 2026: 10.00 JOD'), findsOneWidget);
  });

  testWidgets('a driver who has never charged gets a sentence, not a chart', (tester) async {
    await pumpPage(tester, empty: true);

    expect(find.text('You have not spent anything on charging yet.'), findsOneWidget);
    expect(find.text('You have not charged anywhere this month.'), findsOneWidget);
  });

  test('the model slices its own days', () {
    final spending =
        DriverSpending.fromJson(spendingJson()['data'] as Map<String, dynamic>);

    expect(spending.days.length, 14);
    expect(spending.lastDays(7).length, 7);
    expect(spending.lastDays(50).length, 14);

    // Only days that had charging count towards the average: 20, 30 and 10.
    expect(spending.averagePerActiveDay(spending.days), 20.0);

    expect(spending.busiest(spending.days)?.spent, 30.0);
    expect(spending.isEmpty, isFalse);
  });
}
