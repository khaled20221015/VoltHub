// Dashboard AND My Station Status
import 'booking.dart';
import 'charger.dart';
import 'formats.dart';
/*
OwnerStatus
            OwnerPlace
                      OwnerBay
                      OwnerBay
                      OwnerBay
            OwnerPlace
                      OwnerBay
                      OwnerBay
                      OwnerBay
            OwnerPlace
                      OwnerBay
                      OwnerBay
                      OwnerBay
*/

class OwnerStatus {
  const OwnerStatus({
    required this.serverNow,
    required this.approvedPlaces,
    required this.dashboardMinPlaces,
    required this.dashboardUnlocked,
    required this.places,
  });

  final DateTime serverNow;

  final int approvedPlaces;

  // 5 station 
  final int dashboardMinPlaces;

  final bool dashboardUnlocked;

  final List<OwnerPlace> places;

  // Getters:
  int get baysInUse => _countBays(BayNowStatus.inUse);

  int get baysAvailable => _countBays(BayNowStatus.available);

  int get waitingForApproval => places.where((place) => place.approval == ApprovalStatus.pending).length;

  int _countBays(BayNowStatus status) => places
      .expand((place) => place.bays)
      .where((bay) => bay.nowStatus == status)
      .length;

  factory OwnerStatus.fromJson(Map<String, dynamic> json) => OwnerStatus(
        serverNow: DateTime.tryParse(json['serverNow'] as String? ?? '') ?? DateTime.now(),
        approvedPlaces: json['approvedPlaces'] as int? ?? 0,
        dashboardMinPlaces: json['dashboardMinPlaces'] as int? ?? 5,
        dashboardUnlocked: json['dashboardUnlocked'] as bool? ?? false,
        places: (json['places'] as List? ?? const [])
            .map((e) => OwnerPlace.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class OwnerPlace {
  const OwnerPlace({
    required this.chargerId,
    required this.name,
    required this.type,
    required this.address,
    required this.approval,
    required this.opensAtMinutes,
    required this.closesAtMinutes,
    required this.bays,
    required this.bookingsToday,
    required this.nextBooking,
    this.averageStars,
    this.ratingCount = 0,
  });

  final int chargerId;
  final String name;
  final ChargerType type;
  final String? address;

  final ApprovalStatus approval;

  final int opensAtMinutes;
  final int closesAtMinutes;

  final List<OwnerBay> bays;

  // Number of bookings for the day, excluding cancelled ones.
  final int bookingsToday;


  final NextBooking? nextBooking;

  /// What drivers rated this place. Null while nobody has.
  final double? averageStars;
  final int ratingCount;


  bool get isHome => type == ChargerType.home;
  bool get isApproved => approval == ApprovalStatus.approved;

  /// "Open all day", or "Open 06:00 – 23:00".
  String get hoursLabel => hoursLabelOf(opensAtMinutes, closesAtMinutes);

  factory OwnerPlace.fromJson(Map<String, dynamic> json) => OwnerPlace(
        chargerId: json['chargerId'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        type: Charger.typeFrom(json['type'] as String?),
        address: json['address'] as String?,
        approval: Charger.approvalFrom(json['approval'] as String?),
        opensAtMinutes: clockToMinutes(json['opensAt'] as String?),
        closesAtMinutes: clockToMinutes(json['closesAt'] as String?, minutesPerDay),
        bays: (json['bays'] as List? ?? const [])
            .map((e) => OwnerBay.fromJson(e as Map<String, dynamic>))
            .toList(),
        bookingsToday: json['bookingsToday'] as int? ?? 0,
        nextBooking: json['nextBooking'] == null
            ? null
            : NextBooking.fromJson(json['nextBooking'] as Map<String, dynamic>),
        averageStars: (json['averageStars'] as num?)?.toDouble(),
        ratingCount: json['ratingCount'] as int? ?? 0,
      );
}



class OwnerBay {
  const OwnerBay({
    required this.bayId,
    required this.label,
    required this.speed,
    required this.powerKw,
    required this.nowStatus,
    required this.busyUntilMinutes,
  });

  final int bayId;
  final String label;
  final ChargingSpeed speed;
  final double powerKw;

  /// Right now. Null while the place is not approved: nobody can book it yet.
  final BayNowStatus? nowStatus;

  final int? busyUntilMinutes;

  bool get isFast => speed == ChargingSpeed.fast;

  /// "Fast · 60 kW"
  String get speedAndPower =>
      '${isFast ? 'Fast' : 'Slow'} · ${powerKw.toStringAsFixed(powerKw % 1 == 0 ? 0 : 1)} kW';

  factory OwnerBay.fromJson(Map<String, dynamic> json) {
    final status = json['nowStatus'] as String?;
    final busyUntil = json['busyUntil'] as String?;

    return OwnerBay(
      bayId: json['bayId'] as int? ?? 0,
      label: json['label'] as String? ?? '',
      speed: (json['speed'] as String?)?.toLowerCase() == 'fast' ? ChargingSpeed.fast : ChargingSpeed.slow,
      powerKw: (json['powerKw'] as num?)?.toDouble() ?? 0,
      nowStatus: status == null ? null : bayNowStatusFrom(status),
      busyUntilMinutes: busyUntil == null ? null : clockToMinutes(busyUntil),
    );
  }
}


class NextBooking {
  const NextBooking({
    required this.bayLabel, 
    required this.fromMinutes, 
    required this.toMinutes
    });

  final String bayLabel;
  final int fromMinutes;
  final int toMinutes;

  factory NextBooking.fromJson(Map<String, dynamic> json) => NextBooking(
        bayLabel: json['bayLabel'] as String? ?? '',
        fromMinutes: clockToMinutes(json['from'] as String?),
        toMinutes: clockToMinutes(json['to'] as String?),
      );
}


class OwnerDashboard {
  const OwnerDashboard({
    required this.from,
    required this.to,
    required this.currency,
    required this.totalEarnings,
    required this.totalBookings,
    required this.places,
    required this.busyHours,
    required this.totalBays,
  });

  /// The first of this month, and today.
  final DateTime from;
  final DateTime to;

  final String currency;
  final double totalEarnings;
  final int totalBookings;

  final List<PlaceEarnings> places;

  final List<double> busyHours;

  final int totalBays;

  double get stationsEarnings => _sum(ChargerType.station);
  double get homesEarnings => _sum(ChargerType.home);

  double _sum(ChargerType type) => places
  .where((place) => place.type == type)
  .fold<int>(0, (sum, place) => sum + (place.earnings * 100).round()) / 100;

  factory OwnerDashboard.fromJson(Map<String, dynamic> json) => OwnerDashboard(
        from: DateTime.tryParse(json['from'] as String? ?? '') ?? DateTime.now(),
        to: DateTime.tryParse(json['to'] as String? ?? '') ?? DateTime.now(),
        currency: json['currency'] as String? ?? 'JOD',
        totalEarnings: (json['totalEarnings'] as num?)?.toDouble() ?? 0,
        totalBookings: json['totalBookings'] as int? ?? 0,
        places: (json['places'] as List? ?? const [])
            .map((e) => PlaceEarnings.fromJson(e as Map<String, dynamic>))
            .toList(),
        busyHours: _twentyFourHours(json['busyHours'] as List?),
        totalBays: json['totalBays'] as int? ?? 0,
      );

       static List<double> _twentyFourHours(List? raw) => [
        for (var hour = 0; hour < 24; hour++)
          raw != null && hour < raw.length ? (raw[hour] as num?)?.toDouble() ?? 0 : 0,
      ];
}

class PlaceEarnings {
  const PlaceEarnings({
    required this.chargerId,
    required this.name,
    required this.type,
    required this.earnings,
    required this.bookings,
  });

  final int chargerId;
  final String name;
  final ChargerType type;

  final double earnings;

  final int bookings;

  bool get isHome => type == ChargerType.home;

  factory PlaceEarnings.fromJson(Map<String, dynamic> json) => PlaceEarnings(
        chargerId: json['chargerId'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        type: Charger.typeFrom(json['type'] as String?),
        earnings: (json['earnings'] as num?)?.toDouble() ?? 0,
        bookings: json['bookings'] as int? ?? 0,
      );
}
