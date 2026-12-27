// The Charger model with no network in sight: parsing what the API sends, and
// the little bits of text the map and the sheet read off it.

import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/charger.dart';

/// A station with a slow bay and a fast one, shaped exactly like the JSON
/// GET /api/chargers returns.
Map<String, dynamic> stationJson() => {
      'id': 6,
      'name': 'Al Olaya Hub',
      'address': 'Al Olaya, Riyadh',
      'latitude': 24.6931,
      'longitude': 46.6856,
      'type': 'Station',
      'status': 'Available',
      'ownerName': 'Sara Owner',
      'distanceKm': 2.5,
      'bays': [
        {
          'id': 1,
          'label': 'Bay 1',
          'speed': 'Slow',
          'pricePerKWh': 0.85,
          'powerKw': 7.4,
          'status': 'Available',
        },
        {
          'id': 2,
          'label': 'Bay 2',
          'speed': 'Fast',
          'pricePerKWh': 1.20,
          'powerKw': 60.0,
          'status': 'Available',
        },
      ],
    };

Map<String, dynamic> homeJson() => {
      'id': 8,
      'name': 'Mustafa hassan',
      'address': 'Al Nakheel',
      'latitude': 24.7500,
      'longitude': 46.6400,
      'type': 'Home',
      'status': 'InUse',
      'ownerName': 'Sara Owner',
      'distanceKm': 0.6,
      'bays': [
        {
          'id': 3,
          'label': 'Bay 1',
          'speed': 'Slow',
          'pricePerKWh': 0.55,
          'powerKw': 7.4,
          'status': 'Available',
        },
      ],
    };

void main() {
  group('Charger.fromJson', () {
    test('reads a station and both of its bays', () {
      final charger = Charger.fromJson(stationJson());

      expect(charger.id, 6);
      expect(charger.name, 'Al Olaya Hub');
      expect(charger.type, ChargerType.station);
      expect(charger.isHome, isFalse);
      expect(charger.status, ChargerStatus.available);
      expect(charger.ownerName, 'Sara Owner');
      expect(charger.bays.length, 2);
    });

    test('reads a home and its single bay', () {
      final charger = Charger.fromJson(homeJson());

      expect(charger.isHome, isTrue);
      expect(charger.status, ChargerStatus.inUse);
      expect(charger.bays.length, 1);
    });

    test('survives a charger with no bays at all', () {
      final charger = Charger.fromJson({...stationJson()}..remove('bays'));

      expect(charger.bays, isEmpty);
      expect(charger.slowBay, isNull);
      expect(charger.fastBay, isNull);
    });

    test('leaves distance null when the app never sent a position', () {
      final charger = Charger.fromJson({...stationJson()}..remove('distanceKm'));

      expect(charger.distanceKm, isNull);
      expect(charger.distanceLabel, isEmpty);
    });
  });

  group('picking a bay by speed', () {
    test('a station offers both speeds', () {
      final charger = Charger.fromJson(stationJson());

      expect(charger.slowBay!.pricePerKWh, 0.85);
      expect(charger.fastBay!.pricePerKWh, 1.20);
      expect(charger.fastBay!.isFast, isTrue);
    });

    test('a home offers slow only', () {
      final charger = Charger.fromJson(homeJson());

      expect(charger.slowBay!.pricePerKWh, 0.55);
      expect(charger.fastBay, isNull);
    });

    test('picks the cheapest when several bays share a speed', () {
      final json = stationJson();
      (json['bays'] as List).add({
        'id': 9,
        'label': 'Bay 3',
        'speed': 'Fast',
        'pricePerKWh': 0.99,
        'powerKw': 50.0,
        'status': 'Available',
      });

      final charger = Charger.fromJson(json);

      expect(charger.fastBay!.pricePerKWh, 0.99);
      expect(charger.countOf(ChargingSpeed.fast), 2);
      expect(charger.countOf(ChargingSpeed.slow), 1);
    });
  });

  group('the text the list and the sheet show', () {
    test('distance switches to metres under a kilometre', () {
      Charger at(double km) =>
          Charger.fromJson({...stationJson(), 'distanceKm': km});

      expect(at(0.6).distanceLabel, '600 m');
      expect(at(0.04).distanceLabel, '40 m');
      expect(at(1).distanceLabel, '1.0 km');
      expect(at(2.5).distanceLabel, '2.5 km');
      expect(at(43.7).distanceLabel, '43.7 km');
    });

    test('bay count reads as singular or plural', () {
      expect(Charger.fromJson(homeJson()).bayCountLabel, '1 bay');
      expect(Charger.fromJson(stationJson()).bayCountLabel, '2 bays');
    });

    test('a bay prints its price, speed and power', () {
      final fast = Charger.fromJson(stationJson()).fastBay!;

      expect(fast.priceLabel, '1.20 JOD / kWh');
      expect(fast.speedLabel, 'Fast');
      expect(fast.powerLabel, '60 kW');
    });

    test('power drops the decimal only when it is a whole number', () {
      final slow = Charger.fromJson(stationJson()).slowBay!;

      expect(slow.powerLabel, '7.4 kW');
    });
  });
}
