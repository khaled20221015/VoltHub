import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

// Where VoltHubAPI is listening.
//
// The right address depends on where the app runs, because "localhost" on a
// phone means the phone itself, not your PC:
//
//   Android emulator   http://10.0.2.2:5285        10.0.2.2 is the host PC
//   Real Android phone http://172.20.10.2:5285   your PC's address on the Wi-Fi
//   Web / Windows      http://localhost:5285
//
// A real phone finds the PC by itself (see api_finder.dart): it knocks on
// /api/health of every address on its Wi-Fi and keeps the one that answers.
// So the PC getting a new address needs no new build.
//
// Giving the address at build time is still allowed, and is simply tried first:
//
//   flutter run --release --dart-define=API_URL=http://172.20.10.2:5285
//
// The phone, the PC and the board must be on the same Wi-Fi.
class ApiConfig {
  const ApiConfig._();

  /// Set this to force one address, e.g. 'http://172.20.10.2:5285'.
  static const String? overrideBaseUrl = null;

  /// The address given at build time with `--dart-define=API_URL=...`.
  /// Empty when the build did not give one.
  static const String fromBuild = String.fromEnvironment('API_URL');

  /// The address `ApiFinder` found on the Wi-Fi while the app is open. It wins
  /// over the built in one, because the built in one is what stopped answering.
  static String? found;

  static const int port = 5285;

  static String get baseUrl {
    if (overrideBaseUrl != null) return overrideBaseUrl!;
    if (found != null) return found!;
    if (fromBuild.isNotEmpty) return fromBuild;
    if (kIsWeb) return 'http://localhost:$port';
    if (Platform.isAndroid) return 'http://10.0.2.2:$port';
    return 'http://localhost:$port';
  }

  /// How long to wait before deciding the API is not there.
  static const Duration timeout = Duration(seconds: 10);
}
