// Doneeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeees
import 'formats.dart';

enum ChargerType { station, home }

enum ChargerStatus { available, inUse, offline }

enum ApprovalStatus { pending, approved, rejected }

enum ChargingSpeed { slow, fast }




class ChargingBay {
  const ChargingBay({
    required this.id,
    required this.label, // "Bay 1"
    required this.speed,
    required this.pricePerKWh,
    required this.powerKw,
    required this.status,
  });

  final int id;
  final String label;
  final ChargingSpeed speed;
  final double pricePerKWh;
  final double powerKw;
  final ChargerStatus status;



  // Getter:
  bool get isFast => speed == ChargingSpeed.fast;

  String get speedLabel => isFast ? 'Fast' : 'Slow';

  String get priceLabel => '${pricePerKWh.toStringAsFixed(2)} JOD / kWh';

  String get powerLabel => '${powerKw.toStringAsFixed(powerKw % 1 == 0 ? 0 : 1)} kW';




  factory ChargingBay.fromJson(Map<String, dynamic> json) => ChargingBay(
        id: json['id'] as int? ?? 0,
        label: json['label'] as String? ?? '',
        speed: (json['speed'] as String?)?.toLowerCase() == 'fast'
            ? ChargingSpeed.fast
            : ChargingSpeed.slow,
        pricePerKWh: (json['pricePerKWh'] as num?)?.toDouble() ?? 0,
        powerKw: (json['powerKw'] as num?)?.toDouble() ?? 0,
        status: Charger.statusFrom(json['status'] as String?),
      );
}

class Charger {
  const Charger({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.type, 
    required this.status, 
    required this.bays,
    required this.ownerName,
    required this.distanceKm,
    required this.approval,
    required this.submittedAt,
    this.opensAtMinutes = 0,
    this.closesAtMinutes = minutesPerDay,
  });

  final int id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;

  final ChargerType type;
  final ChargerStatus status;

  final List<ChargingBay> bays;

  final String ownerName;

  final double? distanceKm;

  final ApprovalStatus approval;

  final DateTime? submittedAt;

  final int opensAtMinutes;
  final int closesAtMinutes;


// Getter:
  bool get isOpenAllDay => openAllDay(opensAtMinutes, closesAtMinutes);

  String get hoursLabel => hoursLabelOf(opensAtMinutes, closesAtMinutes, prefix: false);

  bool get isHome => type == ChargerType.home;

  /// False when the API sent no position: fromJson reads a missing one as 0, 0.
  bool get hasLocation => latitude != 0 || longitude != 0;

  ChargingBay? get slowBay => _cheapest(ChargingSpeed.slow);

  ChargingBay? get fastBay => _cheapest(ChargingSpeed.fast);


  int countOf(ChargingSpeed speed) =>
      bays.where((bay) => bay.speed == speed).length;

  String get bayCountLabel =>
      bays.length == 1 ? '1 bay' : '${bays.length} bays';

  String get distanceLabel {
    final km = distanceKm;
    if (km == null) return '';
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  static ChargerType typeFrom(String? raw) =>
      raw?.toLowerCase() == 'home' ? ChargerType.home : ChargerType.station;

  static ApprovalStatus approvalFrom(String? raw) => switch (raw?.toLowerCase()) {
        'approved' => ApprovalStatus.approved,
        'rejected' => ApprovalStatus.rejected,
        _ => ApprovalStatus.pending,
      };

  static ChargerStatus statusFrom(String? raw) => switch (raw?.toLowerCase()) {
        'inuse' => ChargerStatus.inUse,
        'offline' => ChargerStatus.offline,
        _ => ChargerStatus.available,
      };



    ChargingBay? _cheapest(ChargingSpeed speed) {
      final matching = bays.where((bay) => bay.speed == speed).toList()
        ..sort((a, b) => a.pricePerKWh.compareTo(b.pricePerKWh));

      return matching.isEmpty ? null : matching.first;
    }






  factory Charger.fromJson(Map<String, dynamic> json) => Charger(
        id: json['id'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        address: json['address'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
        type: typeFrom(json['type'] as String?),
        status: statusFrom(json['status'] as String?),
        bays: (json['bays'] as List? ?? const [])
            .map((e) => ChargingBay.fromJson(e as Map<String, dynamic>))
            .toList(),
        ownerName: json['ownerName'] as String? ?? '',
        distanceKm: (json['distanceKm'] as num?)?.toDouble(),
        approval: approvalFrom(json['approval'] as String?),
        submittedAt: DateTime.tryParse(json['submittedAt'] as String? ?? ''),
        opensAtMinutes: clockToMinutes(json['opensAt'] as String?),
        closesAtMinutes: clockToMinutes(json['closesAt'] as String?, minutesPerDay),
      );
}
