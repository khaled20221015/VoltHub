// The app finding the laptop on the Wi-Fi by itself (lib/core/api_finder.dart),
// with a fake network: no real addresses are knocked on.
//
// This file has to stay on its own: ApiClient is created once per test file,
// and here it must be created inside http.runWithClient so it talks to the
// fake laptop below. One MockClient serves every test in the file.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:volthub/core/api_client.dart';
import 'package:volthub/core/api_config.dart';
import 'package:volthub/core/api_finder.dart';

/// A pretend Wi-Fi with one laptop on it. The phone is 172.20.10.3.
class FakeWifi {
  /// Where the laptop is right now, e.g. 'http://172.20.10.2:5285'. null = off.
  String? laptopAt;

  /// Every address knocked on, in order.
  final knocked = <String>[];

  /// Every request the app really sent, as "host".
  final sentTo = <String>[];

  Future<bool> knock(String baseUrl) async {
    knocked.add(baseUrl);
    return baseUrl == laptopAt;
  }

  ApiFinder finder({bool canLook = true}) => ApiFinder(
        canLook: canLook,
        knock: knock,
        phoneAddresses: () async => ['172.20.10.3'],
      );

  Future<http.Response> handle(http.Request request) async {
    sentTo.add(request.url.host);

    if (request.url.origin != laptopAt) {
      throw http.ClientException('Connection refused', request.url);
    }

    return http.Response(
      jsonEncode({
        'success': true,
        'message': 'ok',
        'data': {'average': 4.5, 'count': 2, 'latest': []},
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  final wifi = FakeWifi();
  final client = MockClient(wifi.handle);

  setUp(() {
    wifi
      ..laptopAt = null
      ..knocked.clear()
      ..sentTo.clear();
    ApiConfig.found = null;
  });

  tearDown(() {
    ApiConfig.found = null;
    ApiFinder.instance = ApiFinder();
  });

  group('addressesNear', () {
    test('an iPhone hotspot: the 13 other addresses come first, then the rest', () {
      final list = ApiFinder.addressesNear('172.20.10.3');

      expect(list.take(13), [
        '172.20.10.1', '172.20.10.2', '172.20.10.4', '172.20.10.5', '172.20.10.6',
        '172.20.10.7', '172.20.10.8', '172.20.10.9', '172.20.10.10', '172.20.10.11',
        '172.20.10.12', '172.20.10.13', '172.20.10.14',
      ]);
      expect(list, hasLength(253));
      expect(list, isNot(contains('172.20.10.3')));
      expect(list.last, '172.20.10.254');
    });

    test('a home router: the neighbours of the phone first', () {
      final list = ApiFinder.addressesNear('192.168.12.65');

      expect(list.first, '192.168.12.66');
      expect(list.take(13), contains('192.168.12.78'));
      expect(list, isNot(contains('192.168.12.65')));
      expect(list.toSet(), hasLength(list.length));
    });
  });

  group('look', () {
    test('finds the laptop and remembers it in ApiConfig.found', () async {
      wifi.laptopAt = 'http://172.20.10.2:5285';

      final found = await wifi.finder().look();

      expect(found, 'http://172.20.10.2:5285');
      expect(ApiConfig.found, 'http://172.20.10.2:5285');
      expect(ApiConfig.baseUrl, 'http://172.20.10.2:5285');
      // The address it had, then only the first group of 32 neighbours.
      expect(wifi.knocked.length, lessThanOrEqualTo(1 + ApiFinder.together));
    });

    test('keeps the address it has when that one answers', () async {
      wifi.laptopAt = ApiConfig.baseUrl;

      final found = await wifi.finder().look();

      expect(found, ApiConfig.baseUrl);
      expect(ApiConfig.found, isNull);
      expect(wifi.knocked, hasLength(1));
    });

    test('no laptop on the Wi-Fi: null, and no second search right away', () async {
      final finder = wifi.finder();

      expect(await finder.look(), isNull);
      expect(wifi.knocked, hasLength(1 + 253));

      wifi.knocked.clear();
      expect(await finder.look(), isNull);
      expect(wifi.knocked, hasLength(1), reason: 'only the current address, no full search');
    });

    test('where it cannot look (web, Windows) it knocks on nothing', () async {
      wifi.laptopAt = 'http://172.20.10.2:5285';

      expect(await wifi.finder(canLook: false).look(), isNull);
      expect(wifi.knocked, isEmpty);
    });
  });

  group('ApiClient', () {
    test('before the first request, a dead address is swapped for the laptop', () async {
      await http.runWithClient(() async {
        wifi.laptopAt = 'http://172.20.10.2:5285';
        ApiFinder.instance = wifi.finder();

        final summary = await ApiClient.instance.stationRatings(1);

        expect(summary.count, 2);
        expect(wifi.sentTo, ['172.20.10.2'], reason: 'went straight to the laptop');
      }, () => client);
    });

    test('the laptop moves: the request is sent again to its new address', () async {
      await http.runWithClient(() async {
        // The app already knows the laptop, and the start check passes.
        wifi.laptopAt = 'http://172.20.10.2:5285';
        ApiConfig.found = 'http://172.20.10.2:5285';
        ApiFinder.instance = wifi.finder();
        await ApiFinder.instance.checkAtStart();

        // Then the laptop joins again and gets another address.
        wifi.laptopAt = 'http://172.20.10.6:5285';

        final summary = await ApiClient.instance.stationRatings(1);

        expect(summary.count, 2);
        expect(wifi.sentTo, ['172.20.10.2', '172.20.10.6']);
        expect(ApiConfig.baseUrl, 'http://172.20.10.6:5285');
      }, () => client);
    });

    test('no laptop anywhere: the usual "Cannot reach" message, sent only once', () async {
      await http.runWithClient(() async {
        ApiFinder.instance = wifi.finder();

        await expectLater(
          ApiClient.instance.stationRatings(1),
          throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Cannot reach'))),
        );
        expect(wifi.sentTo, hasLength(1));
      }, () => client);
    });
  });
}
