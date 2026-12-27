import 'package:flutter/material.dart';

import '../../../core/charger.dart';
import '../../../core/google_maps.dart';

// "Directions in Google Maps": leaves VoltHub and opens the route to this
// station or home charger, so the driver can get there.
//
// Used by: StationInfoCard.
class DirectionsButton extends StatelessWidget {
  const DirectionsButton({
    super.key,
    required this.charger,
    this.openMaps = openGoogleMapsDirections,
  });

  final Charger charger;

  /// What a tap does with the position. Only the tests pass their own, so
  /// they can check it without leaving the app.
  final Future<bool> Function(double latitude, double longitude) openMaps;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    final opened = await openMaps(charger.latitude, charger.longitude);

    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps on this device.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: FilledButton.icon(
        onPressed: () => _open(context),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        icon: const Icon(Icons.directions_rounded, size: 20),
        label: const Text('Directions in Google Maps'),
      ),
    );
  }
}
