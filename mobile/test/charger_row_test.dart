// The row under the map. It answers one question — what is near me — so the
// name and the distance belong in it and the price does not.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:volthub/core/charger.dart';
import 'package:volthub/features/map/widgets/charger_row.dart';
import 'package:volthub/theme/app_theme.dart';

import 'charger_test.dart' show stationJson, homeJson;

/// Puts one row on screen with the app's own theme behind it.
Future<void> pumpRow(
  WidgetTester tester,
  Charger charger, {
  VoidCallback? onTap,
}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ChargerRow(charger: charger, onTap: onTap ?? () {}),
        ),
      ),
    );

void main() {
  testWidgets('shows the name, the kind and the distance', (tester) async {
    await pumpRow(tester, Charger.fromJson(stationJson()));

    expect(find.text('Al Olaya Hub'), findsOneWidget);
    expect(find.text('Station · Al Olaya, Riyadh'), findsOneWidget);
    expect(find.text('2.5 km'), findsOneWidget);
    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
  });

  testWidgets('never shows a price — that lives in the details sheet',
      (tester) async {
    await pumpRow(tester, Charger.fromJson(stationJson()));

    expect(find.textContaining('0.85'), findsNothing);
    expect(find.textContaining('1.20'), findsNothing);
    expect(find.textContaining('JOD'), findsNothing);
  });

  testWidgets('a home gets the house icon, a station gets the station icon',
      (tester) async {
    await pumpRow(tester, Charger.fromJson(homeJson()));
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    expect(find.byIcon(Icons.ev_station_rounded), findsNothing);

    await pumpRow(tester, Charger.fromJson(stationJson()));
    expect(find.byIcon(Icons.ev_station_rounded), findsOneWidget);
    expect(find.byIcon(Icons.home_rounded), findsNothing);
  });

  testWidgets('hides the distance when the app has no position',
      (tester) async {
    final noPosition =
        Charger.fromJson({...stationJson()}..remove('distanceKm'));

    await pumpRow(tester, noPosition);

    expect(find.text('Al Olaya Hub'), findsOneWidget);
    expect(find.byIcon(Icons.place_outlined), findsNothing);
  });

  testWidgets('falls back to the kind when there is no address',
      (tester) async {
    final noAddress = Charger.fromJson({...homeJson(), 'address': ''});

    await pumpRow(tester, noAddress);

    expect(find.text('Home charger'), findsOneWidget);
  });

  testWidgets('tapping it opens the details', (tester) async {
    var taps = 0;

    await pumpRow(
      tester,
      Charger.fromJson(stationJson()),
      onTap: () => taps++,
    );

    await tester.tap(find.byType(ChargerRow));
    await tester.pump();

    expect(taps, 1);
  });
}
