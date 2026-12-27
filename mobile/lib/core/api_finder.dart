import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;

import 'api_config.dart';

// Finds the laptop that runs VoltHubAPI on the phone's Wi-Fi, so the app keeps
// working when the laptop gets a new address. It is the same idea as the API
// finding the board: knock on a small address and keep the one that answers.
//
//   1. Knock on GET /api/health of the address the app already has
//      (built in with API_URL, or found earlier).
//   2. No answer? Knock on every address of the phone's Wi-Fi, the 14 around
//      the phone first (that is a whole iPhone hotspot), then the rest.
//   3. The first one that answers "VoltHub" is kept in ApiConfig.found.
//
// Only on a real phone. On the web and on Windows "localhost" is always right.
//
// Used by: ApiClient._send, before the first request and when a request cannot
// reach the API.

/// Asks one address "are you the VoltHub API?". `true` only for a yes.
typedef Knock = Future<bool> Function(String baseUrl);

class ApiFinder {
  ApiFinder({
    bool? canLook,
    Knock? knock,
    Future<List<String>> Function()? phoneAddresses,
  })  : canLook = canLook ?? (!kIsWeb && (Platform.isAndroid || Platform.isIOS)),
        _knock = knock ?? _knockOverHttp,
        _phoneAddresses = phoneAddresses ?? _wifiAddresses;

  /// The one the app uses. Tests put a fake one here.
  static ApiFinder instance = ApiFinder();

  /// How long one address gets to answer. A laptop on the same Wi-Fi answers
  /// in well under a tenth of that.
  static const knockTimeout = Duration(milliseconds: 800);

  /// How many addresses are knocked on at the same time.
  static const together = 32;

  /// After a search that found nothing, failing requests do not search again
  /// for this long, so a laptop that is off does not slow every screen down.
  static const searchAgainAfter = Duration(seconds: 10);

  final bool canLook;
  final Knock _knock;
  final Future<List<String>> Function() _phoneAddresses;

  bool _startChecked = false;
  Future<void>? _start;
  Future<String?>? _looking;
  DateTime? _lastMiss;

  /// Checked once, before the app's first request: is the address we have
  /// really the API? If not, look for it before the first screen waits on it.
  /// Requests that arrive while it runs wait for the same check.
  ///
  /// Once done, only the flag is read: a finished Future is never awaited again,
  /// because widget tests give each test its own clock and an old Future from an
  /// earlier test would never finish in the next one.
  Future<void> checkAtStart() async {
    if (_startChecked || !_mayLook) return;

    await (_start ??= _checkAtStart());
    _startChecked = true;
  }

  Future<void> _checkAtStart() async {
    if (!_mayLook) return;
    if (await _knock(ApiConfig.baseUrl)) return;
    await look();
  }

  /// Looks for the API and returns the address that answered, or `null`.
  /// Two screens asking at once share the same search.
  Future<String?> look() => _looking ??= _lookOnce().whenComplete(() => _looking = null);

  Future<String?> _lookOnce() async {
    if (!_mayLook) return null;

    final current = ApiConfig.baseUrl;
    if (await _knock(current)) return current;

    final missedRecently = _lastMiss != null &&
        DateTime.now().difference(_lastMiss!) < searchAgainAfter;
    if (missedRecently) return null;

    for (final phone in await _phoneAddresses()) {
      final hit = await _firstToAnswer(addressesNear(phone));

      if (hit != null) {
        ApiConfig.found = hit;
        _lastMiss = null;
        return hit;
      }
    }

    _lastMiss = DateTime.now();
    return null;
  }

  // A fixed address in the code is the person's own choice: never look past it.
  bool get _mayLook => canLook && ApiConfig.overrideBaseUrl == null;

  Future<String?> _firstToAnswer(List<String> addresses) async {
    for (var start = 0; start < addresses.length; start += together) {
      final group = addresses
          .skip(start)
          .take(together)
          .map((address) => 'http://$address:${ApiConfig.port}')
          .toList();

      final answers = await Future.wait(group.map(_knock));
      final first = answers.indexOf(true);

      if (first >= 0) return group[first];
    }

    return null;
  }

  /// Every other address of the phone's network, nearest first:
  ///   phone 172.20.10.3  ->  172.20.10.1, .2, .4 … .14, then .15 … .254
  /// The first 14 are a whole iPhone hotspot, so there it is found in one go.
  @visibleForTesting
  static List<String> addressesNear(String phone) {
    final parts = phone.split('.').map(int.parse).toList();
    final mine = parts[3];
    final block = mine & 0xF0;

    final near = [
      for (var n = block + 1; n < block + 15; n++)
        if (n != mine) n,
    ];
    final rest = [
      for (var n = 1; n < 255; n++)
        if (n != mine && !near.contains(n)) n,
    ];

    return [
      for (final n in [...near, ...rest]) '${parts[0]}.${parts[1]}.${parts[2]}.$n',
    ];
  }

  static Future<bool> _knockOverHttp(String baseUrl) async {
    final client = HttpClient()..connectionTimeout = knockTimeout;

    try {
      final request = await client.getUrl(Uri.parse('$baseUrl/api/health')).timeout(knockTimeout);
      final response = await request.close().timeout(knockTimeout);
      final text = await response.transform(utf8.decoder).join().timeout(knockTimeout);

      if (response.statusCode != 200) return false;

      final body = jsonDecode(text);
      return body is Map<String, dynamic> && body['data'] == 'VoltHub';
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  // The phone's own address on Wi-Fi (wlan0 on Android, en0 on an iPhone).
  // Mobile data is left out: the laptop is never there.
  static Future<List<String>> _wifiAddresses() async {
    final cards = await NetworkInterface.list(type: InternetAddressType.IPv4);

    return [
      for (final card in cards)
        if (card.name.startsWith('wlan') || card.name.startsWith('en') || card.name.startsWith('eth'))
          for (final address in card.addresses)
            if (!address.isLoopback) address.address,
    ];
  }
}
