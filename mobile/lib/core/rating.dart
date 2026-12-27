// Ratings after a charging session.
//
//   the EV Driver rates the station     POST /api/bookings/{id}/rating
//   the Station Owner rates the driver  POST /api/owner/sessions/{id}/rating
//
// Both only once the session is over and something really charged. The API
// decides that (Booking.CanBeRated); the app just shows the button when the
// API says canRate.

/// One rating: 1 to 5 stars and an optional comment.
class Rating {
  const Rating({
    required this.id,
    required this.bookingId,
    required this.aboutStation,
    required this.stars,
    required this.comment,
    required this.authorName,
    required this.chargerName,
    required this.createdAt,
  });

  final int id;
  final int bookingId;

  /// True: a driver rated a station. False: an owner rated a driver.
  final bool aboutStation;

  final int stars;
  final String? comment;

  /// First name only of whoever wrote it.
  final String authorName;

  /// The station the session was at.
  final String chargerName;

  final DateTime? createdAt;

  bool get hasComment => comment != null && comment!.trim().isNotEmpty;

  factory Rating.fromJson(Map<String, dynamic> json) => Rating(
        id: json['id'] as int? ?? 0,
        bookingId: json['bookingId'] as int? ?? 0,
        aboutStation: (json['target'] as String?)?.toLowerCase() != 'driver',
        stars: json['stars'] as int? ?? 0,
        comment: json['comment'] as String?,
        authorName: json['authorName'] as String? ?? '',
        chargerName: json['chargerName'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAtUtc'] as String? ?? '')?.toLocal(),
      );

  static Rating? maybe(Object? json) =>
      json is Map<String, dynamic> ? Rating.fromJson(json) : null;
}

/// A station's ratings (station page) or a driver's (their profile).
class RatingSummary {
  const RatingSummary({
    required this.average,
    required this.count,
    required this.latest,
  });

  /// Null while nobody has rated yet.
  final double? average;
  final int count;

  /// Newest first.
  final List<Rating> latest;

  bool get isEmpty => count == 0;

  factory RatingSummary.fromJson(Map<String, dynamic> json) => RatingSummary(
        average: (json['average'] as num?)?.toDouble(),
        count: json['count'] as int? ?? 0,
        latest: (json['latest'] as List? ?? const [])
            .map((e) => Rating.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// One finished session at one of the owner's places, on "Rate drivers".
class OwnerSession {
  const OwnerSession({
    required this.bookingId,
    required this.chargerId,
    required this.chargerName,
    required this.bayLabel,
    required this.start,
    required this.end,
    required this.usedMinutes,
    required this.earned,
    required this.currency,
    required this.driverId,
    required this.driverName,
    required this.driverAverage,
    required this.driverRatingCount,
    required this.canRate,
    required this.myRating,
  });

  final int bookingId;
  final int chargerId;
  final String chargerName;
  final String bayLabel;
  final DateTime start;
  final DateTime end;
  final int usedMinutes;

  /// What this session paid into the owner's wallet.
  final double earned;
  final String currency;

  final int driverId;
  final String driverName;

  /// What owners have rated this driver so far. Null while nobody has.
  final double? driverAverage;
  final int driverRatingCount;

  final bool canRate;

  /// The owner's own rating of the driver, once given.
  final Rating? myRating;

  OwnerSession rated(Rating rating) => OwnerSession(
        bookingId: bookingId,
        chargerId: chargerId,
        chargerName: chargerName,
        bayLabel: bayLabel,
        start: start,
        end: end,
        usedMinutes: usedMinutes,
        earned: earned,
        currency: currency,
        driverId: driverId,
        driverName: driverName,
        driverAverage: driverAverage,
        driverRatingCount: driverRatingCount,
        canRate: false,
        myRating: rating,
      );

  factory OwnerSession.fromJson(Map<String, dynamic> json) => OwnerSession(
        bookingId: json['bookingId'] as int? ?? 0,
        chargerId: json['chargerId'] as int? ?? 0,
        chargerName: json['chargerName'] as String? ?? '',
        bayLabel: json['bayLabel'] as String? ?? '',
        start: DateTime.tryParse(json['startAt'] as String? ?? '') ?? DateTime(2000),
        end: DateTime.tryParse(json['endAt'] as String? ?? '') ?? DateTime(2000),
        usedMinutes: json['usedMinutes'] as int? ?? 0,
        earned: (json['earned'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'JOD',
        driverId: json['driverId'] as int? ?? 0,
        driverName: json['driverName'] as String? ?? '',
        driverAverage: (json['driverAverage'] as num?)?.toDouble(),
        driverRatingCount: json['driverRatingCount'] as int? ?? 0,
        canRate: json['canRate'] as bool? ?? false,
        myRating: Rating.maybe(json['myRating']),
      );
}

/// "4.3" — one decimal, the way the API rounds it.
String starsLabel(double average) => average.toStringAsFixed(1);

/// "1 rating", "12 ratings".
String ratingsCountLabel(int count) => count == 1 ? '1 rating' : '$count ratings';
