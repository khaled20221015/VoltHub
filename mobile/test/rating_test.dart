// Ratings without any API: reading them from JSON, and how a booking card
// shows "Rate this station" only when the API says the session can be rated.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/booking.dart';
import 'package:volthub/core/rating.dart';
import 'package:volthub/features/booking/widgets/booking_card.dart';
import 'package:volthub/features/rating/widgets/star_row.dart';
import 'package:volthub/theme/app_theme.dart';

Booking booking(Map<String, dynamic> extra) => Booking.fromJson({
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
      ...extra,
    });

Future<void> pumpCard(WidgetTester tester, Booking b, {VoidCallback? onRate}) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: SingleChildScrollView(child: BookingCard(booking: b, onRate: onRate))),
      ),
    );

void main() {
  group('reading ratings from the API', () {
    test('a rating', () {
      final r = Rating.fromJson({
        'id': 4,
        'bookingId': 9,
        'target': 'Driver',
        'stars': 2,
        'comment': 'Left the cable on the floor again.',
        'authorName': 'Sara',
        'chargerName': 'Abdali Hub',
        'createdAtUtc': '2026-12-14T09:00:00Z',
      });

      expect(r.aboutStation, isFalse);
      expect(r.stars, 2);
      expect(r.hasComment, isTrue);
      expect(r.authorName, 'Sara');
      expect(r.createdAt, isNotNull);
    });

    test('a summary with nobody rated yet has no average', () {
      final s = RatingSummary.fromJson({'average': null, 'count': 0, 'latest': []});

      expect(s.average, isNull);
      expect(s.isEmpty, isTrue);
    });

    test('a booking carries canRate and the driver\'s own rating', () {
      expect(booking({}).canRate, isFalse);
      expect(booking({}).myRating, isNull);

      final rated = booking({
        'canRate': false,
        'myRating': {'id': 1, 'bookingId': 9, 'target': 'Station', 'stars': 5, 'comment': null},
      });
      expect(rated.myRating!.stars, 5);
      expect(rated.myRating!.aboutStation, isTrue);
      expect(rated.myRating!.hasComment, isFalse);
    });

    test('an owner session, before and after rating', () {
      final s = OwnerSession.fromJson({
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
      });

      expect(s.canRate, isTrue);
      expect(s.driverAverage, 4.2);

      final after = s.rated(const Rating(
        id: 1, bookingId: 7, aboutStation: false, stars: 3, comment: null,
        authorName: 'Sara', chargerName: 'Abdali Hub', createdAt: null,
      ));
      expect(after.canRate, isFalse);
      expect(after.myRating!.stars, 3);
    });

    test('labels', () {
      expect(starsLabel(4), '4.0');
      expect(starsLabel(4.25), '4.3');
      expect(ratingsCountLabel(1), '1 rating');
      expect(ratingsCountLabel(12), '12 ratings');
    });
  });

  group('booking card', () {
    testWidgets('a finished session the API says can be rated shows "Rate this station"', (tester) async {
      var tapped = false;
      await pumpCard(tester, booking({'canRate': true}), onRate: () => tapped = true);

      expect(find.text('Rate this station'), findsOneWidget);

      await tester.tap(find.text('Rate this station'));
      expect(tapped, isTrue);
    });

    testWidgets('no button without onRate (still running, cancelled unused, or nothing charged)', (tester) async {
      await pumpCard(tester, booking({'status': 'Cancelled', 'usedMinutes': 0, 'usedCost': 0}));

      expect(find.text('Rate this station'), findsNothing);
      expect(find.text('Your rating'), findsNothing);
    });

    testWidgets('an already rated booking shows the stars and comment instead', (tester) async {
      await pumpCard(
        tester,
        booking({
          'myRating': {'id': 1, 'bookingId': 9, 'target': 'Station', 'stars': 4, 'comment': 'Fast and easy.'},
        }),
        onRate: () {},
      );

      expect(find.text('Rate this station'), findsNothing);
      expect(find.text('Your rating'), findsOneWidget);
      expect(find.text('“Fast and easy.”'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
    });
  });

  testWidgets('StarRow draws halves', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const Scaffold(body: StarRow(stars: 3.5))));

    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(find.byIcon(Icons.star_half_rounded), findsOneWidget);
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
  });
}
