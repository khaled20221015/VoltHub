import 'package:geolocator/geolocator.dart';

enum LocationProblem {
  serviceOff,
  denied,
  deniedForever,
  timedOut,
  failed,
}

class LocationResult {
  const LocationResult._({this.latitude, this.longitude, this.problem});

  const LocationResult.found(double lat, double lng)
      : this._(latitude: lat, longitude: lng);

  const LocationResult.problem(LocationProblem problem)
      : this._(problem: problem);

  final double? latitude;
  final double? longitude;
  final LocationProblem? problem;

  bool get hasPosition => latitude != null && longitude != null;

  String? get message => switch (problem) {
        LocationProblem.serviceOff =>
          'Location is switched off on this device. Turn it on to see what is near you.',
        LocationProblem.denied =>
          'VoltHub needs your location to sort chargers by distance.',
        LocationProblem.deniedForever =>
          'Location is blocked for VoltHub. Turn it on in Settings to sort by distance.',
        LocationProblem.timedOut =>
          'Could not get a fix on your position. Showing every charger instead.',
        LocationProblem.failed =>
          'Could not read your position. Showing every charger instead.',
        null => null,
      };
}

class LocationService {
  const LocationService._();

  static const instance = LocationService._();

  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.problem(LocationProblem.serviceOff);
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.problem(LocationProblem.deniedForever);
      }

      if (permission == LocationPermission.denied) {
        return const LocationResult.problem(LocationProblem.denied);
      }

  
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );

      return LocationResult.found(position.latitude, position.longitude);
    } on LocationServiceDisabledException {
      return const LocationResult.problem(LocationProblem.serviceOff);
    } on PermissionDeniedException {
      return const LocationResult.problem(LocationProblem.denied);
    } on Exception {

      return await _lastKnown() ??
          const LocationResult.problem(LocationProblem.timedOut);
    }
  }

  Future<LocationResult?> _lastKnown() async {
    try {
      final position = await Geolocator.getLastKnownPosition();

      if (position == null) return null;

      return LocationResult.found(position.latitude, position.longitude);
    } on Exception {
      return null;
    }
  }
  Future<void> openSettings() => Geolocator.openAppSettings();
}
