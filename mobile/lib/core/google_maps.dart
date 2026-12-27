import 'package:url_launcher/url_launcher.dart';

// Sends the user out of VoltHub to Google Maps, with the route already set to
// a charging place.
//
// Only the destination is sent. Google Maps starts the route from where the
// phone is, so this works even if the user refused VoltHub the location
// permission. It is an ordinary link: no API key and nothing to pay for.
//
// Used by:
//   features/station/widgets/directions_button.dart

/// https://www.google.com/maps/dir/?api=1&destination=31.95,35.92&travelmode=driving
Uri googleMapsDirections(double latitude, double longitude) =>
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '$latitude,$longitude',
      'travelmode': 'driving',
    });

/// Opens the Google Maps app, or the browser on a device that does not have
/// it. False when neither could be opened.
Future<bool> openGoogleMapsDirections(double latitude, double longitude) async {
  try {
    return await launchUrl(
      googleMapsDirections(latitude, longitude),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}
