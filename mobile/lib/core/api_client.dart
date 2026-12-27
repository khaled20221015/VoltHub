import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_finder.dart';
import 'booking.dart';
import 'charger.dart';
import 'charging.dart';
import 'owner.dart';
import 'rating.dart';
import 'spending.dart';
import 'wallet.dart';
import 'wallet_store.dart';


class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  final _http = http.Client();

  Session? session;

  bool get isSignedIn => session != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (session != null) 'Authorization': 'Bearer ${session!.accessToken}',
      };


  Future<String?> register({
    required String fullName,
    required String userName,
    required String email,
    String? phoneNumber,
    required String password,
    required String role,
  }) async {
    try {
      final body = await _send(
        'POST',
        '/api/auth/register',
        body: {
          'fullName': fullName,
          'userName': userName,
          'email': email,
          if (phoneNumber != null && phoneNumber.isNotEmpty)
            'phoneNumber': phoneNumber,
          'password': password,
          'role': role,
        },
      );

      if (body.success) return null;

      return body.fieldErrors ?? body.message;
    } on ApiException catch (e) {
      return e.message;
    }
  }


  Future<String?> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final body = await _send(
        'POST',
        '/api/auth/login',
        body: {'userNameOrEmail': identifier, 'password': password},
      );

      if (body.success) {
        session = Session.fromJson(body.data as Map<String, dynamic>);

        WalletStore.instance.clear();

        return null;
      }

      return body.message;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  // ---------------------------------------------------------------------------
  // Forgot password — three public calls, no session needed.
  // ---------------------------------------------------------------------------

  /// Step 1: asks the API to email a 6 digit code. Returns null on success.

  Future<String?> forgotPassword(String email) async {
    try {
      final body = await _send(
        'POST',
        '/api/auth/forgot-password',
        body: {'email': email},
      );

      if (body.success) return null;

      return body.fieldErrors ?? body.message;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Step 2: checks the code from the email. Returns null when it is right.
  Future<String?> verifyResetCode({
    required String email,
    required String code,
  }) async {
    try {
      final body = await _send(
        'POST',
        '/api/auth/verify-reset-code',
        body: {'email': email, 'code': code},
      );

      if (body.success) return null;

      return body.fieldErrors ?? body.message;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Step 3: sets the new password with the same code. Returns null on success.
  Future<String?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final body = await _send(
        'POST',
        '/api/auth/reset-password',
        body: {
          'email': email,
          'code': code,
          'newPassword': newPassword,
          'confirmPassword': confirmPassword,
        },
      );

      if (body.success) return null;

      return body.fieldErrors ?? body.message;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  // ---------------------------------------------------------------------------
  // Chargers — reading is open to everyone, so the map works before sign in.
  // ---------------------------------------------------------------------------

  /// Every charger on the map. Pass a position to get them nearest first with
  /// the distance filled in, which is what the list under the map shows.
  Future<List<Charger>> chargers({
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) async {
    final query = <String, String>{
      if (latitude != null) 'latitude': '$latitude',
      if (longitude != null) 'longitude': '$longitude',
      if (radiusKm != null) 'radiusKm': '$radiusKm',
    };

    final body = await _send('GET', '/api/chargers', query: query);

    if (!body.success) throw ApiException(body.message);

    return (body.data as List? ?? [])
        .map((e) => Charger.fromJson(e as Map<String, dynamic>))
        .toList();
  }

 
  Future<String?> addCharger({
    required String name,
    String? address,
    required ChargerType type,
    required double latitude,
    required double longitude,
    required List<NewBay> bays,
    String? opensAt,
    String? closesAt,
  }) async {
    try {
      final body = await _send(
        'POST',
        '/api/chargers',
        body: {
          'name': name,
          if (address != null && address.isNotEmpty) 'address': address,
          'type': type == ChargerType.home ? 'Home' : 'Station',
          'latitude': latitude,
          'longitude': longitude,
          'opensAt': ?opensAt,
          'closesAt': ?closesAt,
          'bays': bays.map((bay) => bay.toJson()).toList(),
        },
      );

      if (body.success) return null;

      return body.fieldErrors ?? body.message;
    } on ApiException catch (e) {
      return e.message;
    }
  }


  Future<List<Charger>> pendingChargers() async {
    final body = await _send('GET', '/api/chargers/pending');

    if (!body.success) throw ApiException(body.message);

    return (body.data as List? ?? [])
        .map((e) => Charger.fromJson(e as Map<String, dynamic>))
        .toList();
  }


  Future<String?> reviewCharger({
    required int id,
    required bool approve,
  }) async {
    try {
      final body = await _send(
        'POST',
        '/api/chargers/$id/review',
        body: {'approve': approve},
      );

      if (body.success) return null;

      return body.fieldErrors ?? body.message;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  // ---------------------------------------------------------------------------
  // Bookings — holding a bay and paying for it from the wallet.
  // ---------------------------------------------------------------------------

  Future<ChargerAvailability> availability({
    required int chargerId,
    DateTime? date,
  }) async {
    final day = date == null
        ? null
        : '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}'; 
            // YYYY-MM-DD

    final body = await _send(
      'GET',
      '/api/bookings/availability',
      query: {'chargerId': '$chargerId', 'date': ?day},
    );

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return ChargerAvailability.fromJson(body.data as Map<String, dynamic>);
  }


  Future<Booking> createBooking({
    required int bayId,
    required DateTime start,
    required DateTime end,
  }) async {
    final body = await _send(
      'POST',
      '/api/bookings',
      body: {
        'bayId': bayId,
        'startAt': start.toIso8601String(),
        'endAt': end.toIso8601String(),
      },
    );

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return Booking.fromJson(body.data as Map<String, dynamic>);
  }


  Future<Booking> cancelBooking(int id) async {
    final body = await _send('POST', '/api/bookings/$id/cancel');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return Booking.fromJson(body.data as Map<String, dynamic>);
  }

 
  Future<ChargingSession> chargingSession(int bookingId) async {
    final body = await _send('GET', '/api/bookings/$bookingId/charging');

    if (!body.success) throw ApiException(body.message);

    return ChargingSession.fromJson(body.data as Map<String, dynamic>);
  }

  
  Future<ChargingSession> continueCharging(int bookingId) async {
    final body = await _send('POST', '/api/bookings/$bookingId/charging/continue');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return ChargingSession.fromJson(body.data as Map<String, dynamic>);
  }

  Future<ChargingSession> endCharging(int bookingId) async {
    final body = await _send('POST', '/api/bookings/$bookingId/charging/end');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return ChargingSession.fromJson(body.data as Map<String, dynamic>);
  }

  Future<List<Booking>> myBookings() async {
    final body = await _send('GET', '/api/bookings/mine');

    if (!body.success) throw ApiException(body.message);

    return (body.data as List? ?? [])
        .map((e) => Booking.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // EV Driver — their own numbers. There is no driver id to send.
  // ---------------------------------------------------------------------------


  Future<DriverSpending> driverSpending() async {
    final body = await _send('GET', '/api/driver/spending');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return DriverSpending.fromJson(body.data as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Station Owner — their own places. There is no owner id to send.
  // ---------------------------------------------------------------------------

  Future<OwnerStatus> ownerStatus() async {
    final body = await _send('GET', '/api/owner/status');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return OwnerStatus.fromJson(body.data as Map<String, dynamic>);
  }

 
  Future<OwnerDashboard> ownerDashboard() async {
    final body = await _send('GET', '/api/owner/dashboard');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return OwnerDashboard.fromJson(body.data as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Ratings — only after a session is over and something really charged.
  // ---------------------------------------------------------------------------

  /// What drivers said about one station. No sign in needed.
  Future<RatingSummary> stationRatings(int chargerId) async {
    final body = await _send('GET', '/api/chargers/$chargerId/ratings');

    if (!body.success) throw ApiException(body.message);

    return RatingSummary.fromJson(body.data as Map<String, dynamic>);
  }

  /// EV Driver: rates the station of one of their finished bookings.
  Future<Rating> rateStation({
    required int bookingId,
    required int stars,
    String? comment,
  }) async {
    final body = await _send(
      'POST',
      '/api/bookings/$bookingId/rating',
      body: {'stars': stars, if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim()},
    );

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return Rating.fromJson(body.data as Map<String, dynamic>);
  }

  /// EV Driver: what station owners said about them.
  Future<RatingSummary> myDriverRatings() async {
    final body = await _send('GET', '/api/driver/ratings');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return RatingSummary.fromJson(body.data as Map<String, dynamic>);
  }

  /// Station Owner: finished sessions at their places, newest first.
  Future<List<OwnerSession>> ownerSessions() async {
    final body = await _send('GET', '/api/owner/sessions');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return (body.data as List? ?? [])
        .map((e) => OwnerSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Station Owner: rates the driver of a finished session at their place.
  Future<Rating> rateDriver({
    required int bookingId,
    required int stars,
    String? comment,
  }) async {
    final body = await _send(
      'POST',
      '/api/owner/sessions/$bookingId/rating',
      body: {'stars': stars, if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim()},
    );

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return Rating.fromJson(body.data as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Wallet — always the signed in user's own. There is no id to send.
  // ---------------------------------------------------------------------------

 
  Future<Wallet> wallet() async {
    final body = await _send('GET', '/api/wallet');

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return Wallet.fromJson(body.data as Map<String, dynamic>);
  }


  Future<Wallet> topUp({required double amount, String? cardLast4}) async {
    final body = await _send(
      'POST',
      '/api/wallet/top-up',
      body: {
        'amount': amount,
        if (cardLast4 != null && cardLast4.isNotEmpty) 'cardLast4': cardLast4,
      },
    );

    if (!body.success) throw ApiException(body.fieldErrors ?? body.message);

    return Wallet.fromJson(body.data as Map<String, dynamic>);
  }

  Future<void> logout() async {
    final token = session?.refreshToken;

    session = null;
    WalletStore.instance.clear();

    if (token == null) return;

    try {
      await _send('POST', '/api/auth/logout', body: {'refreshToken': token});
    } on ApiException {
    }
  }

  // ---------------------------------------------------------------------------
  // Plumbing
  // ---------------------------------------------------------------------------

  Future<_Envelope> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    // On a real phone: make sure the address is the laptop's before the first request.
    await ApiFinder.instance.checkAtStart();

    final tried = ApiConfig.baseUrl;

    try {
      return await _sendTo(tried, method, path, body: body, query: query);
    } on _Unreachable catch (problem) {
      // The laptop may have a new address on the Wi-Fi. Look for it, and if it
      // moved, send once more to the new address. The first try never reached
      // the API (it was not at that address), so sending again is safe.
      final found = await ApiFinder.instance.look();

      if (found == null || found == tried) throw ApiException(problem.message);

      try {
        return await _sendTo(found, method, path, body: body, query: query);
      } on _Unreachable catch (again) {
        throw ApiException(again.message);
      }
    }
  }

  Future<_Envelope> _sendTo(
    String base,
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$base$path')
        .replace(queryParameters: query?.isEmpty ?? true ? null : query);

    try {
      final request = http.Request(method, uri)..headers.addAll(_headers);

      if (body != null) request.body = jsonEncode(body);

      final streamed = await _http.send(request).timeout(ApiConfig.timeout);
      final response = await http.Response.fromStream(streamed);

      if (response.body.isEmpty) {
        throw ApiException('The server answered ${response.statusCode} with no body.');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('The server sent something the app cannot read.');
      }

      return _Envelope.fromJson(decoded);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw _Unreachable('$base did not answer in time.');
    } on SocketException {
      throw _Unreachable(_unreachableAt(base));
    } on http.ClientException {
      throw _Unreachable(_unreachableAt(base));
    } on FormatException {
      throw const ApiException('The server sent something the app cannot read.');
    }
  }

  static String _unreachableAt(String base) => 'Cannot reach $base. Is the API running?';
}

// The request never got an answer: wrong address, laptop off, or no Wi-Fi.
// Only _send sees it; screens get an ApiException with the same message.
class _Unreachable implements Exception {
  const _Unreachable(this.message);

  final String message;
}

class _Envelope {
  const _Envelope({
    required this.success,
    required this.message,
    this.data,
    this.errors,
  });

  final bool success;
  final String message;
  final Object? data;

  final Map<String, dynamic>? errors;

  String? get fieldErrors {
    if (errors == null || errors!.isEmpty) return null;

    final lines = <String>[];

    for (final entry in errors!.entries) {
      final value = entry.value;
      if (value is List) lines.addAll(value.map((e) => e.toString()));
    }

    return lines.isEmpty ? null : lines.join(String.fromCharCode(10));
  }

  factory _Envelope.fromJson(Map<String, dynamic> json) => _Envelope(
        success: json['success'] as bool? ?? false,
        message: json['message'] as String? ?? 'Something went wrong.',
        data: json['data'],
        errors: (json['errors'] as Map?)?.cast<String, dynamic>(),
      );
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

// -----------------------------------------------------------------------------
// What POST /api/auth/login gives back
// -----------------------------------------------------------------------------

class Session {
  const Session({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final SessionUser user;

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        accessToken: json['accessToken'] as String? ?? '',
        refreshToken: json['refreshToken'] as String? ?? '',
        user: SessionUser.fromJson(
          (json['user'] as Map<String, dynamic>?) ?? const {},
        ),
      );
}

class SessionUser {
  const SessionUser({
    required this.id,
    required this.userName,
    required this.email,
    required this.fullName,
    required this.roles,
    this.phoneNumber,
    this.createdAt,
  });

  final int id;
  final String userName;
  final String email;
  final String fullName;
  final List<String> roles;

  final String? phoneNumber;

  final DateTime? createdAt;

  
  bool get isEvDriver => roles.contains('EV Driver');

  factory SessionUser.fromJson(Map<String, dynamic> json) => SessionUser(
        id: json['id'] as int? ?? 0,
        userName: json['userName'] as String? ?? '',
        email: json['email'] as String? ?? '',
        fullName: json['fullName'] as String? ?? '',
        roles: (json['roles'] as List?)?.cast<String>() ?? const [],
        phoneNumber: json['phoneNumber'] as String?,
        createdAt: DateTime.tryParse(json['createdAtUtc'] as String? ?? '')?.toLocal(),
      );
}

// -----------------------------------------------------------------------------
// What the add-a-charger form sends up
// -----------------------------------------------------------------------------

class NewBay {
  const NewBay({
    required this.speed,
    required this.pricePerKWh,
    required this.powerKw,
    this.label,
  });

  final ChargingSpeed speed;
  final double pricePerKWh;
  final double powerKw;

  final String? label;

  Map<String, dynamic> toJson() => {
        if (label != null && label!.isNotEmpty) 'label': label,
        'speed': speed == ChargingSpeed.fast ? 'Fast' : 'Slow',
        'pricePerKWh': pricePerKWh,
        'powerKw': powerKw,
      };
}
