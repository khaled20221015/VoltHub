// One card on My bookings. It shows the station, the date, the time from and
// to, and the money: charging, the booking fee and the total. Nothing else,
// except the keypad code on a booking at a station that has a keypad.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/booking.dart';
import 'package:volthub/features/booking/widgets/booking_card.dart';
import 'package:volthub/theme/app_theme.dart';
import 'package:volthub/widgets/keypad_code_box.dart';

Booking booking(Map<String, dynamic> extra) => Booking.fromJson({
      'id': 9,
      'chargerName': 'Salem zaid',
      'bayLabel': 'Bay 1',
      'speed': 'Slow',
      'startAt': '2026-09-13T21:35:00',
      'endAt': '2026-09-13T21:40:00',
      'estimatedCost': 44.0,
      'bookingFee': 0.5,
      'totalCharged': 44.5,
      'currency': 'JOD',
      // A settled booking carries what was actually charged for. A booking
      // that charged for its whole slot kept all of it; the cancelled ones
      // below say otherwise in their own extra.
      'usedMinutes': 5,
      'usedCost': 44.0,
      ...extra,
    });

Future<void> pumpCard(WidgetTester tester, Booking b, {VoidCallback? onCancel}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: BookingCard(booking: b, onCancel: onCancel)),
      ),
    );

void main() {
  testWidgets('shows the station, date, time and the three amounts', (tester) async {
    await pumpCard(tester, booking({'status': 'Completed'}));

    expect(find.text('Salem zaid'), findsOneWidget);
    expect(find.text('13 Sep 2026 · 21:35 – 21:40'), findsOneWidget);

    expect(find.text('Charging'), findsOneWidget);
    expect(find.text('44.00 JOD'), findsOneWidget);
    expect(find.text('Booking fee'), findsOneWidget);
    expect(find.text('0.50 JOD'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('44.50 JOD'), findsOneWidget);
  });

  testWidgets('shows nothing else: no status, bay, speed or minutes', (tester) async {
    await pumpCard(tester, booking({'status': 'Completed'}));

    for (final text in ['Completed', 'Bay 1', 'Slow', '5 min', 'Paid', 'Refunded']) {
      expect(find.textContaining(text), findsNothing, reason: text);
    }
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('cancelled before it started: says so, and only the fee was taken', (tester) async {
    await pumpCard(
      tester,
      booking({'status': 'Cancelled', 'usedMinutes': 0, 'usedCost': 0, 'refundAmount': 44.0}),
    );

    expect(find.text('Booking cancelled'), findsOneWidget);

    // Nothing was charged, so there is no Charging line at all.
    expect(find.text('Charging'), findsNothing);
    expect(find.textContaining('0.00'), findsNothing);

    expect(find.text('Booking fee'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('0.50 JOD'), findsNWidgets(2));
  });

  testWidgets('cancelled after it started: also shows the minutes that were used', (tester) async {
    await pumpCard(
      tester,
      booking({'status': 'Cancelled', 'usedMinutes': 2, 'usedCost': 17.6, 'refundAmount': 26.4}),
    );

    expect(find.text('Booking cancelled'), findsOneWidget);
    expect(find.text('Charging'), findsOneWidget);
    expect(find.text('17.60 JOD'), findsOneWidget);
    expect(find.text('0.50 JOD'), findsOneWidget);
    expect(find.text('18.10 JOD'), findsOneWidget);
  });

  testWidgets('a booking that was not cancelled never says it was', (tester) async {
    await pumpCard(tester, booking({'status': 'Confirmed'}));

    expect(find.text('Booking cancelled'), findsNothing);
  });

  testWidgets('a booking that can still be cancelled keeps its Cancel button', (tester) async {
    var tapped = false;

    await pumpCard(tester, booking({'status': 'Confirmed'}), onCancel: () => tapped = true);

    await tester.tap(find.text('Cancel booking'));
    expect(tapped, isTrue);
  });

  testWidgets('a booking at a station with a keypad shows its code and when it works', (tester) async {
    await pumpCard(tester, booking({'status': 'Confirmed', 'accessCode': '482913'}));

    final box = tester.widget<KeypadCodeBox>(find.byType(KeypadCodeBox));
    expect(box.code, '482913');

    // One box per digit.
    for (final digit in ['4', '8', '2', '9', '1', '3']) {
      expect(find.descendant(of: find.byType(KeypadCodeBox), matching: find.text(digit)), findsOneWidget);
    }
    expect(find.text('KEYPAD CODE'), findsOneWidget);
    expect(find.textContaining('It works from 21:35 to 21:40'), findsOneWidget);

    // The money is still there under it.
    expect(find.text('44.50 JOD'), findsOneWidget);
  });

  testWidgets('no code, no code box', (tester) async {
    await pumpCard(tester, booking({'status': 'Confirmed'}));

    expect(find.byType(KeypadCodeBox), findsNothing);
    expect(find.text('KEYPAD CODE'), findsNothing);
  });
}
