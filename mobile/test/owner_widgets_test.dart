// The Station Owner's screens, piece by piece, with made up data: the
// earnings bar chart and one place on "My station status".

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/owner.dart';
import 'package:volthub/features/station_owner/dashboard/widgets/busy_hours_chart.dart';
import 'package:volthub/features/station_owner/dashboard/widgets/earnings_bar_chart.dart';
import 'package:volthub/features/station_owner/status/widgets/place_status_card.dart';
import 'package:volthub/theme/app_theme.dart';

import 'owner_test.dart' show dashboardJson, statusJson;

Future<void> pump(WidgetTester tester, Widget child, {double width = 360}) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Center(child: SizedBox(width: width, child: child)),
          ),
        ),
      ),
    );

void main() {
  final dashboard = OwnerDashboard.fromJson(dashboardJson());
  final status = OwnerStatus.fromJson(statusJson());

  group('EarningsBarChart', () {
    testWidgets('shows every place with its value and bookings, highest first', (tester) async {
      await pump(tester, EarningsBarChart(places: dashboard.places, currency: 'JOD'));

      for (final text in ['TestName', '1,733.79 JOD', '50 bookings', 'Al Wurud Charging', '1,632.85 JOD', 'Salem zaid', '0.00 JOD']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      final first = tester.getTopLeft(find.text('TestName')).dy;
      final last = tester.getTopLeft(find.text('Salem zaid')).dy;
      expect(first, lessThan(last));
    });

    testWidgets('bar length follows earnings, and a place that earned nothing has no bar', (tester) async {
      await pump(tester, EarningsBarChart(places: dashboard.places, currency: 'JOD'));

      final top = tester.getSize(find.byKey(const ValueKey('bar-18'))).width;
      final second = tester.getSize(find.byKey(const ValueKey('bar-13'))).width;
      final home = tester.getSize(find.byKey(const ValueKey('bar-8'))).width;

      expect(top, greaterThan(second));
      expect(second, greaterThan(home));
      expect(second / top, closeTo(1632.85 / 1733.79, 0.01));
      expect(find.byKey(const ValueKey('bar-10')), findsNothing);
    });

    testWidgets('the longest bar leaves room for its value, even on a narrow phone', (tester) async {
      await pump(tester, EarningsBarChart(places: dashboard.places, currency: 'JOD'), width: 300);

      final chart = tester.getRect(find.byType(EarningsBarChart));
      final value = tester.getRect(find.text('1,733.79 JOD'));

      expect(value.right, lessThanOrEqualTo(chart.right + 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('bars are thin: the length carries the number', (tester) async {
      await pump(tester, EarningsBarChart(places: dashboard.places, currency: 'JOD'));

      expect(tester.getSize(find.byKey(const ValueKey('bar-18'))).height, lessThanOrEqualTo(24));
    });
  });

  group('BusyHoursChart', () {
    Future<void> pumpHours(WidgetTester tester, List<double> hours) =>
        pump(tester, BusyHoursChart(busyHours: hours, totalBays: 11));

    testWidgets('draws a column for every hour and names the busiest one', (tester) async {
      await pumpHours(tester, dashboard.busyHours);

      for (var hour = 0; hour < 24; hour++) {
        expect(find.byKey(ValueKey('hour-$hour')), findsOneWidget, reason: 'hour $hour');
      }

      // 09:00 and 15:00 tie at 1.79; the earlier one is named.
      expect(find.text('Busiest: 09:00 – 10:00, 1.8 of 11 bays in use on average'), findsOneWidget);

      final nine = tester.getSize(find.byKey(const ValueKey('hour-9'))).height;
      final seven = tester.getSize(find.byKey(const ValueKey('hour-7'))).height;
      final three = tester.getSize(find.byKey(const ValueKey('hour-3'))).height;

      expect(nine, greaterThan(seven));
      expect(three, 0);
    });

    testWidgets('tapping a column reads that hour, and tapping it again goes back', (tester) async {
      await pumpHours(tester, dashboard.busyHours);

      await tester.tap(find.byKey(const ValueKey('hour-22')));
      await tester.pump();
      expect(find.text('22:00 – 23:00: 0.6 of 11 bays in use on average'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('hour-22')));
      await tester.pump();
      expect(find.textContaining('Busiest:'), findsOneWidget);
    });

    testWidgets('columns stay thin and inside the chart on a narrow phone', (tester) async {
      await pump(tester, BusyHoursChart(busyHours: dashboard.busyHours, totalBays: 11), width: 300);

      final chart = tester.getRect(find.byType(BusyHoursChart));
      final last = tester.getRect(find.byKey(const ValueKey('hour-23')));

      expect(tester.getSize(find.byKey(const ValueKey('hour-9'))).width, lessThanOrEqualTo(24));
      expect(last.right, lessThanOrEqualTo(chart.right + 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a month with nothing gone by yet says so', (tester) async {
      await pumpHours(tester, List<double>.filled(24, 0));

      expect(find.text('No bookings have gone by yet this month.'), findsOneWidget);
    });
  });

  group('PlaceStatusCard', () {
    testWidgets('an approved station shows each bay right now, and today', (tester) async {
      await pump(tester, PlaceStatusCard(place: status.places[0]));

      expect(find.text('Al Olaya Hub'), findsOneWidget);
      expect(find.text('Station · Open all day'), findsOneWidget);
      expect(find.text('Available now'), findsOneWidget);
      expect(find.text('In use until 14:30'), findsOneWidget);
      expect(find.text('Today: 3 bookings · next 15:30 – 17:00, Bay 1'), findsOneWidget);
    });

    testWidgets('a quiet home says there is nothing today', (tester) async {
      await pump(tester, PlaceStatusCard(place: status.places[1]));

      expect(find.text('Home · Open 06:00 – 23:00'), findsOneWidget);
      expect(find.text('No bookings today'), findsOneWidget);
    });

    testWidgets('a place waiting for approval says so instead of showing bays', (tester) async {
      await pump(tester, PlaceStatusCard(place: status.places[2]));

      expect(find.textContaining('Waiting for an administrator'), findsOneWidget);
      expect(find.text('Available now'), findsNothing);
      expect(find.textContaining('Today'), findsNothing);
    });
  });
}
