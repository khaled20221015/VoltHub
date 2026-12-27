// The station page's pieces, drawn with made up data and no network: the bay
// card, the start time grid, the summary before confirming, and the page as
// someone who has not signed in, or is not an EV Driver, sees it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/api_client.dart';
import 'package:volthub/core/booking.dart';
import 'package:volthub/core/charger.dart';
import 'package:volthub/features/station/station_details_page.dart';
import 'package:volthub/features/station/station_formats.dart';
import 'package:volthub/features/station/widgets/bay_card.dart';
import 'package:volthub/features/station/widgets/booking_summary_sheet.dart';
import 'package:volthub/features/station/widgets/duration_picker.dart';
import 'package:volthub/features/station/widgets/pick_chip.dart';
import 'package:volthub/features/station/widgets/start_time_picker.dart';
import 'package:volthub/theme/app_theme.dart';

import 'booking_test.dart' show availabilityJson;

Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

/// The chip showing [label], so a test can ask whether it can be tapped.
PickChip chip(WidgetTester tester, String label) =>
    tester.widget<PickChip>(find.widgetWithText(PickChip, label));

void main() {
  final day = ChargerAvailability.fromJson(availabilityJson());
  final bay1 = day.bays[0]; // booked 10:00 – 11:00
  final bay3 = day.bays[2]; // out of service

  group('BayCard', () {
    testWidgets('shows the bay, its status right now, and from when to when it is free', (tester) async {
      await pump(
        tester,
        BayCard(bay: bay1, currency: 'JOD', when: 'tomorrow', selected: false, onTap: () {}),
      );

      expect(find.text('Bay 1 · Slow · 11 kW'), findsOneWidget);
      expect(find.text('0.85 JOD/kWh'), findsOneWidget);
      expect(find.text('In use until 11:00'), findsOneWidget);
      expect(find.text('Free tomorrow: 06:00 – 10:00  ·  11:00 – 23:00'), findsOneWidget);
    });

    testWidgets('an out of service bay says so', (tester) async {
      await pump(
        tester,
        BayCard(bay: bay3, currency: 'JOD', when: 'tomorrow', selected: false, onTap: null),
      );

      expect(find.text('Out of service'), findsOneWidget);
      expect(find.text('Out of service, so it cannot be booked'), findsOneWidget);
    });

    testWidgets('a fully booked bay says so', (tester) async {
      final full = BayAvailability.fromJson({
        'bayId': 4,
        'label': 'Bay 4',
        'nowStatus': 'InUse',
        'busyUntil': '23:00',
        'free': [],
        'booked': [
          {'from': '06:00', 'to': '23:00', 'mine': false},
        ],
      });

      await pump(tester, BayCard(bay: full, currency: 'JOD', when: 'today', selected: false, onTap: null));

      expect(find.text('Fully booked today'), findsOneWidget);
    });
  });

  group('StartTimePicker', () {
    Future<List<int>> pumpPicker(WidgetTester tester, int minutes) async {
      final picked = <int>[];

      await pump(
        tester,
        StartTimePicker(
          day: day,
          bay: bay1,
          minutes: minutes,
          when: 'tomorrow',
          selected: null,
          onPick: picked.add,
        ),
      );

      return picked;
    }

    testWidgets('the example: 10:00 and 10:30 cannot be picked, 11:00 and 11:30 can', (tester) async {
      final picked = await pumpPicker(tester, 30);

      // Nothing can start between 10:00 and 11:00, so that hour has no row.
      expect(find.widgetWithText(PickChip, '10:00'), findsNothing);
      expect(find.widgetWithText(PickChip, '10:30'), findsNothing);

      expect(chip(tester, '11:00').onTap, isNotNull);
      expect(chip(tester, '11:30').onTap, isNotNull);

      await tester.tap(find.widgetWithText(PickChip, '11:30'));
      expect(picked, [11 * 60 + 30]);
    });

    testWidgets('shows only the start times: a missing time is a booked time', (tester) async {
      await pumpPicker(tester, 30);

      expect(find.textContaining('Free tomorrow'), findsNothing);
      expect(find.textContaining('Booked'), findsNothing);
      expect(find.byType(PickChip), findsWidgets);
    });

    testWidgets('a start whose hour would run into the booking is struck through', (tester) async {
      final picked = await pumpPicker(tester, 60);

      expect(chip(tester, '09:00').onTap, isNotNull);
      expect(chip(tester, '09:15').onTap, isNull);
      expect(chip(tester, '09:45').onTap, isNull);

      await tester.tap(find.widgetWithText(PickChip, '09:15'));
      expect(picked, isEmpty);
    });
  });

  testWidgets('length chips sit side by side, each as wide as its words', (tester) async {
    await pump(
      tester,
      DurationPicker(
        choices: day.durationChoices,
        selected: 60,
        fitsSomewhere: (_) => true,
        onPick: (_) {},
      ),
    );

    final short = tester.getRect(find.widgetWithText(PickChip, '15 min'));
    final next = tester.getRect(find.widgetWithText(PickChip, '30 min'));

    expect(short.width, lessThan(120));
    expect(next.top, short.top, reason: 'on the same line, not stacked');
  });

  testWidgets('the summary lists station, bay, date, start, end and duration, then confirms', (tester) async {
    bool? confirmed;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  confirmed = await BookingSummarySheet.show(
                    context,
                    station: 'Al Olaya Hub',
                    bay: bay1,
                    date: DateTime(2026, 9, 15),
                    start: 11 * 60,
                    minutes: 90,
                    quote: day.quote(bay1, 90),
                    currency: 'JOD',
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    for (final (label, value) in [
      ('Station', 'Al Olaya Hub'),
      ('Bay', 'Bay 1 · Slow · 11 kW'),
      ('Date', 'Tue 15 Sep 2026'),
      ('Start', '11:00'),
      ('End', '12:30'),
      ('Duration', '1 h 30 min'),
      ('Total', '14.53 JOD'),
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
      expect(find.text(value), findsOneWidget, reason: value);
    }

    await tester.tap(find.text('Confirm booking'));
    await tester.pumpAndSettle();

    expect(confirmed, isTrue);
  });

  testWidgets('signed out, the page shows the station and its bays and asks to sign in', (tester) async {
    final charger = Charger.fromJson({
      'id': 6,
      'name': 'Al Olaya Hub',
      'address': 'Al Olaya, Riyadh',
      'type': 'Station',
      'status': 'Available',
      'ownerName': 'Sara Owner',
      'opensAt': '06:00',
      'closesAt': '23:00',
      'bays': [
        {'id': 1, 'label': 'Bay 1', 'speed': 'Slow', 'pricePerKWh': 0.85, 'powerKw': 7.4},
        {'id': 2, 'label': 'Bay 2', 'speed': 'Fast', 'pricePerKWh': 1.2, 'powerKw': 60},
      ],
    });

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: StationDetailsPage(charger: charger)),
    );

    expect(find.text('Charging station · 2 bays'), findsOneWidget);
    expect(find.text('06:00 – 23:00'), findsOneWidget);
    expect(find.text('Bay 1 · Slow · 7.4 kW'), findsOneWidget);
    expect(find.text('Bay 2 · Fast · 60 kW'), findsOneWidget);
    expect(find.text('Sign in to book a bay'), findsOneWidget);
  });

  // Booking is what switches a bay on, and only drivers charge cars.
  for (final role in ['Station Owner', 'Admin']) {
    testWidgets('signed in as $role, the page shows the station and its bays but offers no booking', (tester) async {
      ApiClient.instance.session = Session(
        accessToken: 'test',
        refreshToken: '',
        user: SessionUser(id: 3, userName: 'sara', email: '', fullName: 'Sara', roles: [role]),
      );
      addTearDown(() => ApiClient.instance.session = null);

      final charger = Charger.fromJson({
        'id': 20,
        'name': 'Arduino Demo',
        'type': 'Station',
        'status': 'Available',
        'bays': [
          {'id': 20, 'label': 'Bay 1', 'speed': 'Slow', 'pricePerKWh': 0.85, 'powerKw': 11},
        ],
      });

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: StationDetailsPage(charger: charger)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bay 1 · Slow · 11 kW'), findsOneWidget);
      expect(find.text('Booking is for EV Drivers'), findsOneWidget);
      expect(find.textContaining('You are signed in as $role.'), findsOneWidget);

      // No sign in card, and none of the booking steps.
      expect(find.text('Sign in to book a bay'), findsNothing);
      expect(find.byType(DurationPicker), findsNothing);
      expect(find.text('Review'), findsNothing);
    });
  }

  test('lengths and days read the way a person says them', () {
    expect(durationLabel(15), '15 min');
    expect(durationLabel(60), '1 h');
    expect(durationLabel(90), '1 h 30 min');
    expect(durationLabel(240), '4 h');

    final today = DateTime(2026, 9, 14); // a Monday
    expect(dayChipLabel(today, 0), 'Today');
    expect(dayChipLabel(today, 1), 'Tomorrow');
    expect(dayChipLabel(today, 2), 'Wed 16');
    expect(dayInSentence(today, 2), 'on Wed 16');
    expect(dayChipLabel(DateTime(2026, 9, 30), 2), 'Fri 2');
  });
}
