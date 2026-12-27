import 'package:latlong2/latlong.dart';

// Where the map looks when it has nothing better to go on.
//
// Both map screens ask the phone for its real position first and move there as
// soon as it answers. This centre is only what they show while that is still
// loading, or when the user refused the location permission, or when the
// device simply has no fix - indoors, or on a desktop browser.
//
// Used by:
//   features/map/map_page.dart          the map of charging places
//   features/map/add_charger_page.dart  where the owner drops the pin
//
// Change [defaultCentre] if you move the project to another city; nothing else
// in the app hard-codes a position.
class MapConfig {
  const MapConfig._();

  /// Downtown Amman, Jordan.
  static const LatLng defaultCentre = LatLng(31.9515, 35.9239);

  /// Wide enough to take in a whole city.
  static const double defaultZoom = 11;
}
