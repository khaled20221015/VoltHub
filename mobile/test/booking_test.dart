// Booking with no network in sight: reading what GET /api/bookings/availability
// sends, working out the start times from the free windows, and the price
// the summary shows.

import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/booking.dart';
import 'package:volthub/core/formats.dart';

/// One station on one day, shaped like the API's answer.
///   Bay 1 has one booking from 10:00 to 11:00 by someone else.
///   Bay 2 is free all day.
///   Bay 3 is out of service.
Map<String, dynamic> availabilityJson() => {
      'chargerId': 6,
      'chargerName': 'Al Olaya Hub',
      'date': '2026-09-15',
      'opensAt': '06:00',
      'closesAt': '23:00',
      'isOpenAllDay': false,
      'serverNow': '2026-09-14T10:05:00',
      'slotMinutes': 15,
      'minMinutes': 15,
      'maxMinutes': 240,
      'maxDaysAhead': 7,
      'bookingFee': 0.5,
      'currency': 'JOD',
      'bays': [
        {
          'bayId': 1,
          'label': 'Bay 1',
          'speed': 'Slow',
          'powerKw': 11.0,
          'pricePerKWh': 0.85,
          'nowStatus': 'InUse',
          'busyUntil': '11:00',
          'free': [
            {'from': '06:00', 'to': '10:00'},
            {'from': '11:00', 'to': '23:00'},
          ],
          'booked': [
            {'from': '10:00', 'to': '11:00', 'mine': false},
          ],
        },
        {
          'bayId': 7,
          'label': 'Bay 2',
          'speed': 'Fast',
          'powerKw': 60.0,
          'pricePerKWh': 1.2,
          'nowStatus': 'Available',
          'busyUntil': null,
          'free': [
            {'from': '06:00', 'to': '23:00'},
          ],
          'booked': [],
        },
        {
          'bayId': 9,
          'label': 'Bay 3',
          'speed': 'Fast',
          'powerKw': 60.0,
          'pricePerKWh': 1.1,
          'nowStatus': 'Offline',
          'busyUntil': null,
          'free': [],
          'booked': [],
        },
      ],
    };

int at(int hour, [int minute = 0]) => hour * 60 + minute;

void main() {
  group('what the API sends about a day', () {
    final day = ChargerAvailability.fromJson(availabilityJson());

    test('reads the hours, the rules and the day', () {
      expect(day.opensAtMinutes, at(6));
      expect(day.closesAtMinutes, at(23));
      expect(day.hoursLabel, 'Open 06:00 – 23:00');
      expect(day.slotMinutes, 15);
      expect(day.date, DateTime(2026, 9, 15));
    });

    test('counts today from the station clock, not the phone', () {
      expect(day.today, DateTime(2026, 9, 14));
    });

    test('reads what each bay is doing right now', () {
      expect(day.bays[0].nowStatus, BayNowStatus.inUse);
      expect(day.bays[0].busyUntilMinutes, at(11));
      expect(day.bays[1].nowStatus, BayNowStatus.available);
      expect(day.bays[1].busyUntilMinutes, isNull);
      expect(day.bays[2].nowStatus, BayNowStatus.offline);
      expect(day.bays[2].isOffline, isTrue);
    });

    test('reads from when to when each bay is free, and what is booked', () {
      final bay = day.bays.first;

      expect(bay.free.map((w) => [w.from, w.to]), [
        [at(6), at(10)],
        [at(11), at(23)],
      ]);
      expect(bay.free.first.label, '06:00 – 10:00');
      expect(bay.booked.single.label, '10:00 – 11:00');
      expect(bay.booked.single.mine, isFalse);
    });

    test('splits the bays into available and not available', () {
      expect(day.availableBays.map((b) => b.label), ['Bay 1', 'Bay 2']);
      expect(day.unavailableBays.map((b) => b.label), ['Bay 3']);
    });

    test('reads "24:00" as the end of the day', () {
      final allDay = ChargerAvailability.fromJson({
        ...availabilityJson(),
        'opensAt': '00:00',
        'closesAt': '24:00',
        'bays': [
          {
            'bayId': 1,
            'label': 'Bay 1',
            'free': [
              {'from': '11:00', 'to': '24:00'},
            ],
          },
        ],
      });

      expect(allDay.isOpenAllDay, isTrue);
      expect(allDay.hoursLabel, 'Open all day');
      expect(allDay.bays.single.free.single.to, 1440);
      expect(allDay.bays.single.free.single.label, '11:00 – 24:00');
    });

    test('prints and reads a clock', () {
      expect(minutesToClock24(390), '06:30');
      expect(minutesToClock24(1440), '24:00');
      expect(clockToMinutes('24:00'), 1440);
    });
  });

  group('start times', () {
    final day = ChargerAvailability.fromJson(availabilityJson());
    final bay1 = day.bays[0];
    final bay2 = day.bays[1];
    final bay3 = day.bays[2];

    test('the example: with 10:00 – 11:00 booked, 10:00 and 10:30 are not offered, 11:00 and 11:30 are', () {
      final starts = day.startTimes(bay1, 30);

      expect(starts.contains(at(10)), isFalse);
      expect(starts.contains(at(10, 30)), isFalse);
      expect(starts.contains(at(11)), isTrue);
      expect(starts.contains(at(11, 30)), isTrue);
    });

    test('a start is only offered when the whole booking fits before the next booking', () {
      final starts = day.startTimes(bay1, 60);

      expect(starts.contains(at(9)), isTrue, reason: '09:00 – 10:00 ends just as the booking starts');
      expect(starts.contains(at(9, 15)), isFalse, reason: '09:15 – 10:15 runs into it');
    });

    test('and before closing time', () {
      final starts = day.startTimes(bay2, 60);

      expect(starts.first, at(6));
      expect(starts.last, at(22));
    });

    test('every start is on a 15 minute mark', () {
      expect(day.startTimes(bay2, 45).every((m) => m % 15 == 0), isTrue);
      expect(day.startTimes(bay2, 15).length, (23 - 6) * 4);
    });

    test('fits agrees with the start times', () {
      expect(day.fits(bay1, at(9, 30), 30), isTrue);
      expect(day.fits(bay1, at(9, 45), 30), isFalse);
      expect(day.fits(bay1, at(10, 30), 15), isFalse);
      expect(day.fits(bay1, at(22, 45), 15), isTrue);
      expect(day.fits(bay1, at(22, 45), 30), isFalse);
    });

    test('a free stretch shorter than the booking offers nothing', () {
      const window = TimeWindow(720, 750); // 12:00 – 12:30

      expect(window.startTimes(60, step: 15), isEmpty);
      expect(window.startTimes(30, step: 15), [720]);
      expect(window.startTimes(15, step: 15), [720, 735]);
    });

    test('an out of service bay offers nothing', () {
      expect(day.startTimes(bay3, 15), isEmpty);
    });
  });

  group('how long', () {
    test('offers 15 minutes up to 4 hours', () {
      final day = ChargerAvailability.fromJson(availabilityJson());

      expect(day.durationChoices, [15, 30, 45, 60, 90, 120, 180, 240]);
    });

    test('keeps inside whatever the API allows', () {
      final day = ChargerAvailability.fromJson({
        ...availabilityJson(),
        'minMinutes': 30,
        'maxMinutes': 120,
      });

      expect(day.durationChoices, [30, 45, 60, 90, 120]);
    });
  });

  group('the price sum', () {
    test('follows Energy = kW × hours and Cost = Energy × price per kWh', () {
      // The worked example: 11 kW for one hour at 0.85 JOD/kWh is 11 kWh and 9.35 JOD.
      const quote = BookingQuote(minutes: 60, powerKw: 11, pricePerKWh: 0.85, bookingFee: 0.5);

      expect(quote.energyKWh, 11.0);
      expect(quote.estimatedCost, 9.35);
      expect(quote.totalCost, 9.85);
    });

    test('half an hour is half the energy', () {
      const quote = BookingQuote(minutes: 30, powerKw: 60, pricePerKWh: 1.2, bookingFee: 0.5);

      expect(quote.energyKWh, 30.0);
      expect(quote.estimatedCost, 36.0);
      expect(quote.totalCost, 36.5);
    });

    test('one 15 minute slot is a quarter of an hour', () {
      const quote = BookingQuote(minutes: 15, powerKw: 7.4, pricePerKWh: 0.85, bookingFee: 0.5);

      expect(quote.hours, 0.25);
      expect(quote.energyKWh, 1.85);
      expect(quote.estimatedCost, 1.57);
      expect(quote.totalCost, 2.07);
    });

    test('rounds money to two places', () {
      const quote = BookingQuote(minutes: 90, powerKw: 7.4, pricePerKWh: 0.85, bookingFee: 0.5);

      expect(quote.energyKWh, 11.1);
      expect(quote.estimatedCost, 9.44);
      expect(quote.totalCost, 9.94);
    });

    test('says how much is missing from the wallet, or nothing when it is covered', () {
      const quote = BookingQuote(minutes: 60, powerKw: 11, pricePerKWh: 0.85, bookingFee: 0.5);

      expect(quote.shortfall(10), isNull);
      expect(quote.shortfall(9.85), isNull);
      expect(quote.shortfall(4.85), 5.0);
      expect(quote.shortfall(0), 9.85);
    });

    test('the page prices a pick with the bay it is on', () {
      final day = ChargerAvailability.fromJson(availabilityJson());

      expect(day.quote(day.bays[0], 60).totalCost, 9.85);
    });
  });

  group('what stopping would keep and give back', () {
    // A 5 minute booking that cost 31.45 plus the 0.50 fee. chargedSeconds is
    // the API's meter: the seconds power was really going into the car.
    Booking booking([int chargedSeconds = 0]) => Booking.fromJson({
          'id': 4,
          'startAt': '2026-09-14T10:00:00',
          'endAt': '2026-09-14T10:05:00',
          'estimatedCost': 31.45,
          'bookingFee': 0.5,
          'totalCharged': 31.95,
          'currency': 'JOD',
          'status': 'Confirmed',
          'canCancel': true,
          'chargedSeconds': chargedSeconds,
        });

    test('nothing charged yet: the whole cost comes back and the fee stays', () {
      final preview = booking().cancelPreview();

      expect(preview.usedMinutes, 0);
      expect(preview.usedCost, 0);
      expect(preview.refund, 31.45);
      expect(preview.feeKept, 0.5);
    });

    test('half a minute of charging keeps one minute at the booked rate', () {
      final preview = booking(30).cancelPreview();

      expect(preview.usedMinutes, 1);
      expect(preview.usedCost, 6.29);
      expect(preview.refund, 25.16);
    });

    test('the whole slot charged: nothing comes back', () {
      final preview = booking(5 * 60).cancelPreview();

      expect(preview.usedMinutes, 5);
      expect(preview.usedCost, 31.45);
      expect(preview.refund, 0);
    });

    test('a bay with no lamp on the board is still priced by the clock', () {
      // Only the Arduino Demo bays can sense a cable. Everywhere else nothing
      // can ever report charging, so pricing by the meter would refund every
      // driver the whole charging cost and pay the owners nothing. Those
      // bookings keep the rule they always had.
      final plain = Booking.fromJson({
        'id': 5,
        'startAt': '2026-09-14T10:00:00',
        'endAt': '2026-09-14T10:05:00',
        'estimatedCost': 31.45,
        'bookingFee': 0.5,
        'totalCharged': 31.95,
        'currency': 'JOD',
        'status': 'Completed',
        'isMetered': false,
        'chargedSeconds': 0,
        'usedMinutes': 5,
        'usedCost': 31.45,
        'refundAmount': 0,
      });

      expect(plain.isMetered, isFalse);
      expect(plain.chargingSpent, 31.45);
      expect(plain.refundAmount, 0);
    });

    test('time with the charger unplugged is never charged for', () {
      // Four minutes into a five minute slot, but the cable was only in for
      // one of them: the driver pays for that one minute, not for four.
      final preview = booking(60).cancelPreview();

      expect(preview.usedMinutes, 1);
      expect(preview.refund, 25.16);
    });

    test('names the state as of now', () {
      expect(booking().stateLabel(DateTime(2026, 9, 14, 9)), 'Upcoming');
      expect(booking().stateLabel(DateTime(2026, 9, 14, 10, 2)), 'In progress');
      expect(booking().stateLabel(DateTime(2026, 9, 14, 11)), 'Finished');
    });
  });

  group('what My bookings shows as spent', () {
    Booking booking(Map<String, dynamic> extra) => Booking.fromJson({
          'id': 8,
          'chargerName': 'Khaled zahi',
          'startAt': '2026-09-13T21:35:00',
          'endAt': '2026-09-13T21:40:00',
          'estimatedCost': 44.0,
          'bookingFee': 0.5,
          'totalCharged': 44.5,
          'currency': 'JOD',
          ...extra,
        });

    test('a booking still running is holding the whole charge', () {
      final b = booking({'status': 'Confirmed'});

      expect(b.chargingSpent, 44.0);
      expect(b.bookingFee, 0.5);
      expect(b.totalSpent, 44.5);
    });

    test('a finished booking cost only the minutes that really charged', () {
      // The slot ran its course, but the cable was only in for part of it, so
      // the rest went back to the wallet when the API settled it.
      final b = booking({
        'status': 'Completed',
        'usedMinutes': 3,
        'usedCost': 26.4,
        'refundAmount': 17.6,
      });

      expect(b.chargingSpent, 26.4);
      expect(b.totalSpent, 26.9);
      expect(b.totalSpent + b.refundAmount, closeTo(b.totalCharged, 0.001));
    });

    test('a cancelled booking cost only the minutes that charged, plus the fee', () {
      final b = booking({
        'status': 'Cancelled',
        'usedMinutes': 2,
        'usedCost': 17.6,
        'refundAmount': 26.4,
      });

      expect(b.chargingSpent, 17.6);
      expect(b.totalSpent, 18.1);

      // What was spent and what came back add up to what was paid.
      expect(b.totalSpent + b.refundAmount, closeTo(b.totalCharged, 0.001));
    });

    test('cancelled before it started: only the fee was spent', () {
      final b = booking({'status': 'Cancelled', 'usedMinutes': 0, 'usedCost': 0, 'refundAmount': 44.0});

      expect(b.chargingSpent, 0);
      expect(b.totalSpent, 0.5);
    });

    test('the total is exact, never 5.999999', () {
      final b = booking({'status': 'Completed', 'estimatedCost': 5.5, 'usedCost': 5.5});

      expect(b.totalSpent, 6.0);
      expect(
        booking({'status': 'Completed', 'usedCost': 0.1, 'bookingFee': 0.2}).totalSpent,
        0.3,
      );
    });
  });

  test('a booking parses what the API confirms', () {
    final booking = Booking.fromJson({
      'id': 3,
      'chargerId': 6,
      'chargerName': 'Al Olaya Hub',
      'bayId': 1,
      'bayLabel': 'Bay 1',
      'speed': 'Slow',
      'powerKw': 11.0,
      'pricePerKWh': 0.85,
      'startAt': '2026-09-14T12:00:00',
      'endAt': '2026-09-14T13:00:00',
      'estimatedEnergyKWh': 11.0,
      'estimatedCost': 9.35,
      'bookingFee': 0.5,
      'totalCharged': 9.85,
      'currency': 'JOD',
      'status': 'Confirmed',
      'walletBalanceAfter': 0.15,
    });

    expect(booking.minutes, 60);
    expect(booking.totalCharged, 9.85);
    expect(booking.walletBalanceAfter, 0.15);
    expect(booking.status, 'Confirmed');

    // Al Olaya Hub has no keypad, so the API sends no code.
    expect(booking.accessCode, isNull);
    expect(booking.hasAccessCode, isFalse);
  });

  test('a booking at the station with a keypad carries its 6 digit code, zeros and all', () {
    final booking = Booking.fromJson({
      'id': 4,
      'chargerName': 'Arduino Demo',
      'bayLabel': 'Bay 1',
      'startAt': '2026-09-19T16:00:00',
      'endAt': '2026-09-19T17:00:00',
      'status': 'Confirmed',
      'accessCode': '004217',
    });

    expect(booking.accessCode, '004217');
    expect(booking.hasAccessCode, isTrue);
  });
}
