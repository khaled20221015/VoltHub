// The way from a station or home charger to Google Maps: the link itself, the
// button on the station page, and what happens when nothing can open it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/charger.dart';
import 'package:volthub/core/google_maps.dart';
import 'package:volthub/features/station/station_details_page.dart';
import 'package:volthub/features/station/widgets/directions_button.dart';
import 'package:volthub/theme/app_theme.dart';

Charger place({String type = 'Station', double? latitude = 31.9515, double? longitude = 35.9239}) =>
    Charger.fromJson({
      'id': 6,
      'name': 'Abdali Hub',
      'type': type,
      'status': 'Available',
      'latitude': latitude,
      'longitude': longitude,
      'bays': [
        {'id': 1, 'label': 'Bay 1', 'speed': 'Slow', 'pricePerKWh': 0.2, 'powerKw': 7.4},
      ],
    });

void main() {
  test('the link asks Google Maps for a driving route to the position', () {
    final link = googleMapsDirections(31.9515, 35.9239);

    expect(link.scheme, 'https');
    expect(link.host, 'www.google.com');
    expect(link.path, '/maps/dir/');
    expect(link.queryParameters, {
      'api': '1',
      'destination': '31.9515,35.9239',
      'travelmode': 'driving',
    });
  });

  for (final type in ['Station', 'Home']) {
    testWidgets('the page of a $type has the button, signed out too', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: StationDetailsPage(charger: place(type: type))),
      );

      expect(find.text('Directions in Google Maps'), findsOneWidget);
    });
  }

  testWidgets('a place with no position on record has no button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StationDetailsPage(charger: place(latitude: null, longitude: null)),
      ),
    );

    expect(find.byType(DirectionsButton), findsNothing);
  });

  for (final opens in [true, false]) {
    testWidgets('a tap sends the position, and ${opens ? 'says nothing' : 'says so'} when it ${opens ? 'opens' : 'fails'}',
        (tester) async {
      (double, double)? sent;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: DirectionsButton(
              charger: place(),
              openMaps: (latitude, longitude) async {
                sent = (latitude, longitude);
                return opens;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Directions in Google Maps'));
      await tester.pump();

      expect(sent, (31.9515, 35.9239));
      expect(
        find.text('Could not open Google Maps on this device.'),
        opens ? findsNothing : findsOneWidget,
      );
    });
  }
}
