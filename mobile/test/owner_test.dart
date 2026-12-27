// The Station Owner's data with no network in sight: reading what
// GET /api/owner/status and GET /api/owner/dashboard send, and how the
// screens write amounts and days.

import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/booking.dart';
import 'package:volthub/core/charger.dart';
import 'package:volthub/core/owner.dart';
import 'package:volthub/features/station_owner/owner_formats.dart';

/// Shaped like the API's answer: one busy station, one quiet home, and one
/// station still waiting for an administrator.
Map<String, dynamic> statusJson({bool unlocked = true}) => {
      'serverNow': '2026-09-14T13:23:41',
      'approvedPlaces': 2,
      'dashboardMinPlaces': 5,
      'dashboardUnlocked': unlocked,
      'places': [
        {
          'chargerId': 6,
          'name': 'Al Olaya Hub',
          'type': 'Station',
          'address': 'Al Olaya, Riyadh',
          'approval': 'Approved',
          'opensAt': '00:00',
          'closesAt': '24:00',
          'bays': [
            {'bayId': 1, 'label': 'Bay 1', 'speed': 'Slow', 'powerKw': 7.4, 'nowStatus': 'Available', 'busyUntil': null},
            {'bayId': 7, 'label': 'Bay 2', 'speed': 'Fast', 'powerKw': 60.0, 'nowStatus': 'InUse', 'busyUntil': '14:30'},
          ],
          'bookingsToday': 3,
          'nextBooking': {'bayLabel': 'Bay 1', 'from': '15:30', 'to': '17:00'},
        },
        {
          'chargerId': 8,
          'name': 'Mustafa hassan',
          'type': 'Home',
          'approval': 'Approved',
          'opensAt': '06:00',
          'closesAt': '23:00',
          'bays': [
            {'bayId': 3, 'label': 'Bay 1', 'speed': 'Slow', 'powerKw': 7.4, 'nowStatus': 'Available', 'busyUntil': null},
          ],
          'bookingsToday': 0,
          'nextBooking': null,
        },
        {
          'chargerId': 21,
          'name': 'New Station',
          'type': 'Station',
          'approval': 'Pending',
          'opensAt': '00:00',
          'closesAt': '24:00',
          'bays': [
            {'bayId': 30, 'label': 'Bay 1', 'speed': 'Fast', 'powerKw': 60.0, 'nowStatus': null, 'busyUntil': null},
          ],
          'bookingsToday': 0,
          'nextBooking': null,
        },
      ],
    };

Map<String, dynamic> dashboardJson() => {
      'from': '2026-09-01',
      'to': '2026-09-14',
      'currency': 'JOD',
      'totalEarnings': 3530.49,
      'totalBookings': 119,
      'places': [
        {'chargerId': 18, 'name': 'TestName', 'type': 'Station', 'earnings': 1733.79, 'bookings': 50},
        {'chargerId': 13, 'name': 'Al Wurud Charging', 'type': 'Station', 'earnings': 1632.85, 'bookings': 48},
        {'chargerId': 8, 'name': 'Mustafa hassan', 'type': 'Home', 'earnings': 163.85, 'bookings': 21},
        {'chargerId': 10, 'name': 'Salem zaid', 'type': 'Home', 'earnings': 0, 'bookings': 0},
      ],
      'totalBays': 11,
      // Quiet until 07:00, busiest at 09:00 and 15:00, quiet again late at night.
      'busyHours': [0, 0, 0, 0, 0, 0, 0, 0.98, 1.65, 1.79, 1.48, 1.44, 1.6, 1.56, 1.35, 1.79, 1.63, 1.65, 1.65, 1.63, 1.67, 1.33, 0.62, 0.15],
    };

void main() {
  group('My station status', () {
    final status = OwnerStatus.fromJson(statusJson());

    test('reads the rule for the dashboard as the API decides it', () {
      expect(status.dashboardUnlocked, isTrue);
      expect(status.dashboardMinPlaces, 5);
      expect(OwnerStatus.fromJson(statusJson(unlocked: false)).dashboardUnlocked, isFalse);
    });

    test('reads each place, its approval and its hours', () {
      expect(status.places.map((p) => p.name), ['Al Olaya Hub', 'Mustafa hassan', 'New Station']);
      expect(status.places[0].isApproved, isTrue);
      expect(status.places[0].hoursLabel, 'Open all day');
      expect(status.places[1].isHome, isTrue);
      expect(status.places[1].hoursLabel, 'Open 06:00 – 23:00');
      expect(status.places[2].approval, ApprovalStatus.pending);
    });

    test('reads what each bay is doing right now', () {
      final bays = status.places[0].bays;

      expect(bays[0].nowStatus, BayNowStatus.available);
      expect(bays[1].nowStatus, BayNowStatus.inUse);
      expect(bays[1].busyUntilMinutes, 14 * 60 + 30);
      expect(bays[1].speedAndPower, 'Fast · 60 kW');

      // A place nobody can book yet has no "now".
      expect(status.places[2].bays.single.nowStatus, isNull);
    });

    test('reads today and the next booking', () {
      final next = status.places[0].nextBooking!;

      expect(status.places[0].bookingsToday, 3);
      expect(next.bayLabel, 'Bay 1');
      expect(next.fromMinutes, 15 * 60 + 30);
      expect(next.toMinutes, 17 * 60);
      expect(status.places[1].nextBooking, isNull);
    });

    test('counts busy and free bays across approved places only', () {
      expect(status.baysInUse, 1);
      expect(status.baysAvailable, 2);
      expect(status.waitingForApproval, 1);
    });
  });

  group('the dashboard', () {
    final dashboard = OwnerDashboard.fromJson(dashboardJson());

    test('reads the month, the total and every place in the order sent', () {
      expect(dashboard.from, DateTime(2026, 9, 1));
      expect(dashboard.to, DateTime(2026, 9, 14));
      expect(dashboard.totalEarnings, 3530.49);
      expect(dashboard.totalBookings, 119);
      expect(dashboard.places.map((p) => p.name), ['TestName', 'Al Wurud Charging', 'Mustafa hassan', 'Salem zaid']);
    });

    test('splits the total into stations and homes, exactly', () {
      expect(dashboard.stationsEarnings, 3366.64);
      expect(dashboard.homesEarnings, 163.85);
      expect(dashboard.stationsEarnings + dashboard.homesEarnings, closeTo(dashboard.totalEarnings, 0.001));
    });

    test('reads the busy hours: always 24, hour 00 first', () {
      expect(dashboard.totalBays, 11);
      expect(dashboard.busyHours.length, 24);
      expect(dashboard.busyHours[0], 0);
      expect(dashboard.busyHours[9], 1.79);
      expect(dashboard.busyHours[23], 0.15);
    });

    test('an answer without busy hours still gives 24 quiet hours', () {
      final old = OwnerDashboard.fromJson({...dashboardJson()}..remove('busyHours'));

      expect(old.busyHours, List<double>.filled(24, 0));
    });

    test('keeps a place that earned nothing', () {
      expect(dashboard.places.last.earnings, 0);
      expect(dashboard.places.last.isHome, isTrue);
    });
  });

  group('how amounts and days are written', () {
    test('amounts get two decimals and a comma every three digits', () {
      expect(amount(0), '0.00');
      expect(amount(5.5), '5.50');
      expect(amount(999.99), '999.99');
      expect(amount(1733.79), '1,733.79');
      expect(amount(6707.04), '6,707.04');
      expect(amount(1234567.8), '1,234,567.80');
    });

    test('a month so far reads as one range', () {
      expect(dayRange(DateTime(2026, 9, 1), DateTime(2026, 9, 14)), '1 – 14 Sep 2026');
      expect(dayRange(DateTime(2026, 10, 1), DateTime(2026, 10, 1)), '1 Oct 2026');
    });

    test('bookings read as one or many', () {
      expect(bookingsLabel(1), '1 booking');
      expect(bookingsLabel(50), '50 bookings');
    });
  });
}
