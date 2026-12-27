import 'charger.dart';
import 'formats.dart';
import 'rating.dart';


class ChargerAvailability {
  const ChargerAvailability({
    required this.chargerId,
    required this.chargerName,
    required this.date,
    required this.opensAtMinutes,
    required this.closesAtMinutes,
    required this.serverNow,
    required this.slotMinutes, // 15
    required this.minMinutes,  // 15
    required this.maxMinutes,  // 240
    required this.maxDaysAhead, // 7
    required this.bookingFee,  // 0.5
    required this.currency,    // "JOD"
    required this.bays, 
  });

  final int chargerId;
  final String chargerName;

  final DateTime date;

  final int opensAtMinutes;
  final int closesAtMinutes;


  final DateTime serverNow;

  final int slotMinutes;

  final int minMinutes;
  final int maxMinutes;

  final int maxDaysAhead;

  final double bookingFee;
  final String currency;

  final List<BayAvailability> bays;


// Getter:
  bool get isOpenAllDay => openAllDay(opensAtMinutes, closesAtMinutes);

  /// "Open all day", or "Open 06:00 – 23:00".
  String get hoursLabel => hoursLabelOf(opensAtMinutes, closesAtMinutes);


  DateTime get today => DateTime(serverNow.year, serverNow.month, serverNow.day);

  // return Bookable
  List<BayAvailability> get availableBays => bays.where((bay) => bay.isBookable).toList();

  // return Not bookable
  List<BayAvailability> get unavailableBays => bays.where((bay) => !bay.isBookable).toList();


  /// The lengths offered as chips: 15 min, 30 min, 45 min, 1 h, 1 h 30 min, 2 h, 3 h and 4 h.
  List<int> get durationChoices => [
        for (final minutes in const [15, 30, 45, 60, 90, 120, 180, 240])
          if (minutes >= minMinutes && minutes <= maxMinutes && minutes % slotMinutes == 0) minutes,
      ];



  List<int> startTimes(BayAvailability bay, int minutes) => [
        for (final window in bay.free) ...window.startTimes(minutes, step: slotMinutes),
      ];



  bool fits(BayAvailability bay, int start, int minutes) =>
      bay.free.any((window) => window.contains(start, start + minutes));


  BookingQuote quote(BayAvailability bay, int minutes) => BookingQuote(
        minutes: minutes,
        powerKw: bay.powerKw,
        pricePerKWh: bay.pricePerKWh,
        bookingFee: bookingFee,
      );

  factory ChargerAvailability.fromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now();
    final slot = json['slotMinutes'] as int? ?? 15;

    return ChargerAvailability(
      chargerId: json['chargerId'] as int? ?? 0,
      chargerName: json['chargerName'] as String? ?? '',
      date: DateTime(date.year, date.month, date.day),
      opensAtMinutes: clockToMinutes(json['opensAt'] as String?),
      closesAtMinutes: clockToMinutes(json['closesAt'] as String?, minutesPerDay),
      serverNow: DateTime.tryParse(json['serverNow'] as String? ?? '') ?? DateTime.now(),
      // Never zero: every loop over the marks steps by this.
      slotMinutes: slot > 0 ? slot : 15,
      minMinutes: json['minMinutes'] as int? ?? 15,
      maxMinutes: json['maxMinutes'] as int? ?? 240,
      maxDaysAhead: json['maxDaysAhead'] as int? ?? 7,
      bookingFee: (json['bookingFee'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'JOD',
      bays: (json['bays'] as List? ?? const [])
          .map((e) => BayAvailability.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}




enum BayNowStatus { available, inUse, closed, offline }



BayNowStatus bayNowStatusFrom(String? raw) => switch (raw?.toLowerCase()) {
      'inuse' => BayNowStatus.inUse,
      'closed' => BayNowStatus.closed,
      'offline' => BayNowStatus.offline,
      _ => BayNowStatus.available,
    };


class BayAvailability {
  const BayAvailability({
    required this.bayId,
    required this.label, // "Bay 1 or Bay 2 or ..."
    required this.speed,
    required this.powerKw,
    required this.pricePerKWh,
    required this.nowStatus,
    required this.busyUntilMinutes,
    required this.free,
    required this.booked,
  });

  final int bayId;
  final String label;
  final ChargingSpeed speed;
  final double powerKw;
  final double pricePerKWh;

  final BayNowStatus nowStatus;

 
  final int? busyUntilMinutes;

  final List<TimeWindow> free;

  final List<BookedWindow> booked;


// Getter:
  bool get isFast => speed == ChargingSpeed.fast;

  String get speedLabel => isFast ? 'Fast' : 'Slow';

  bool get isOffline => nowStatus == BayNowStatus.offline;

  String get powerLabel => '${powerKw.toStringAsFixed(powerKw % 1 == 0 ? 0 : 1)} kW';

  bool get isBookable => free.isNotEmpty;



  // Convert the JSON received from the API into BayAvailability.
  factory BayAvailability.fromJson(Map<String, dynamic> json) {
    final busyUntil = json['busyUntil'] as String?;

    return BayAvailability(
      bayId: json['bayId'] as int? ?? 0,
      label: json['label'] as String? ?? '',
      speed: (json['speed'] as String?)?.toLowerCase() == 'fast'
          ? ChargingSpeed.fast
          : ChargingSpeed.slow,
      powerKw: (json['powerKw'] as num?)?.toDouble() ?? 0,
      pricePerKWh: (json['pricePerKWh'] as num?)?.toDouble() ?? 0,
      nowStatus: bayNowStatusFrom(json['nowStatus'] as String?),
      busyUntilMinutes: busyUntil == null ? null : clockToMinutes(busyUntil),
      free: (json['free'] as List? ?? const [])
          .map((e) => TimeWindow.fromJson(e as Map<String, dynamic>))
          .toList(),
      booked: (json['booked'] as List? ?? const [])
          .map((e) => BookedWindow.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}




// Free Window
class TimeWindow { 
  const TimeWindow(this.from, this.to);

  final int from;
  final int to;

  int get minutes => to - from;

  String get label => '${minutesToClock24(from)} – ${minutesToClock24(to)}';

  bool contains(int start, int end) => from <= start && end <= to;

  List<int> startTimes(int length, {required int step}) => [
        for (var start = from; start + length <= to; start += step) start,
      ];

  factory TimeWindow.fromJson(Map<String, dynamic> json) => TimeWindow(
        clockToMinutes(json['from'] as String?),
        clockToMinutes(json['to'] as String?),
      );
}



class BookedWindow extends TimeWindow {
  const BookedWindow(super.from, super.to, {required this.mine});

// My Booked
  final bool mine; 

  factory BookedWindow.fromJson(Map<String, dynamic> json) => BookedWindow(
        clockToMinutes(json['from'] as String?),
        clockToMinutes(json['to'] as String?),
        mine: json['mine'] as bool? ?? false,
      );
}



class BookingQuote {
  const BookingQuote({
    required this.minutes,   // Booking duration
    required this.powerKw,
    required this.pricePerKWh,
    required this.bookingFee, // 0.5 JOD
  });

  final int minutes;
  final double powerKw;
  final double pricePerKWh;
  final double bookingFee;

  double get hours => minutes / 60;

// Energy = Power × Time
  int get _energyWh => (powerKw * 1000 * hours).round();
  double get energyKWh => _energyWh / 1000;

  /// Price per kWh in thousandths of a dinar.
  int get _priceMilli => (pricePerKWh * 1000).round();

  int get _costQirsh => (_energyWh * _priceMilli / 10000).round();

  int get _feeQirsh => (bookingFee * 100).round();

  double get estimatedCost => _costQirsh / 100;

  double get totalCost => (_costQirsh + _feeQirsh) / 100;

  double? shortfall(double walletBalance) {
    final missing = _costQirsh + _feeQirsh - (walletBalance * 100).round();
    return missing > 0 ? missing / 100 : null;
  }
}

/// A reservation, as the API confirms it.
class Booking {
  const Booking({
    required this.id,
    required this.chargerId,
    required this.chargerName,
    required this.bayId,
    required this.bayLabel,
    required this.speed,
    required this.powerKw,
    required this.pricePerKWh,
    required this.start,
    required this.end,
    required this.energyKWh,
    required this.estimatedCost,
    required this.bookingFee,
    required this.totalCharged,
    required this.currency,
    required this.status,
    required this.canCancel,
    required this.cancelledAt,
    required this.usedMinutes,
    required this.usedCost,
    required this.refundAmount,
    required this.settledAt,
    required this.walletBalanceAfter,
    required this.accessCode,
    required this.isMetered,
    required this.isCharging, 
    required this.awaitingDecision, // The charger disconnected, and the driver didn't answer.
    required this.chargedSeconds,   // Actual charging seconds
    required this.batteryFull,
    this.canRate = false,
    this.myRating,
  });

  final int id;
  final int chargerId;
  final String chargerName;
  final int bayId;
  final String bayLabel;
  final ChargingSpeed speed;
  final double powerKw;
  final double pricePerKWh;
  final DateTime start;
  final DateTime end;
  final double energyKWh;
  final double estimatedCost;
  final double bookingFee;
  final double totalCharged;
  final String currency;
  final String status;


  final bool canCancel;

  final DateTime? cancelledAt;
  final int usedMinutes;
  final double usedCost;
  final double refundAmount;


  final DateTime? settledAt;

  final double? walletBalanceAfter;

  final String? accessCode;

  final bool isMetered;

  final bool isCharging;

  final bool awaitingDecision;

  final int chargedSeconds;

  final bool batteryFull;

  /// True once the session is over, something really charged, and the driver
  /// has not rated the station yet. The API decides it.
  final bool canRate;

  /// The driver's own rating of the station for this booking, once given.
  final Rating? myRating;


// Getter:
  bool get hasAccessCode => accessCode != null && accessCode!.isNotEmpty;

  int get minutes => end.difference(start).inMinutes;

  double get chargingSpent => isLive ? estimatedCost : usedCost;

  double get totalSpent =>
      ((chargingSpent * 100).round() + (bookingFee * 100).round()) / 100;

  bool get isCancelled => status.toLowerCase() == 'cancelled';

  bool get isCompleted => status.toLowerCase() == 'completed';

  bool get isLive => status.toLowerCase() == 'confirmed' || status.toLowerCase() == 'pending';

 


 
  String stateLabel(DateTime now) {
    if (isCancelled) return 'Cancelled';
    if (isCompleted) return 'Completed';
    if (!isLive) return status;
    if (now.isBefore(start)) return 'Upcoming';
    if (now.isBefore(end)) return 'In progress';
    return 'Finished';
  }


  CancelPreview cancelPreview() {
    final duration = minutes;

    var used = (chargedSeconds / 60).ceil();
    if (used > duration) used = duration;
    if (used < 0) used = 0;

    final costQirsh = (estimatedCost * 100).round();
    final usedQirsh = duration == 0 ? 0 : (costQirsh * used / duration).round();

    return CancelPreview(
      usedMinutes: used,
      usedCost: usedQirsh / 100,
      refund: (costQirsh - usedQirsh) / 100,
      feeKept: bookingFee,
    );
  }




  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
        id: json['id'] as int? ?? 0,
        chargerId: json['chargerId'] as int? ?? 0,
        chargerName: json['chargerName'] as String? ?? '',
        bayId: json['bayId'] as int? ?? 0,
        bayLabel: json['bayLabel'] as String? ?? '',
        speed: (json['speed'] as String?)?.toLowerCase() == 'fast'
            ? ChargingSpeed.fast
            : ChargingSpeed.slow,
        powerKw: (json['powerKw'] as num?)?.toDouble() ?? 0,
        pricePerKWh: (json['pricePerKWh'] as num?)?.toDouble() ?? 0,
        start: DateTime.tryParse(json['startAt'] as String? ?? '') ?? DateTime(2000),
        end: DateTime.tryParse(json['endAt'] as String? ?? '') ?? DateTime(2000),
        energyKWh: (json['estimatedEnergyKWh'] as num?)?.toDouble() ?? 0,
        estimatedCost: (json['estimatedCost'] as num?)?.toDouble() ?? 0,
        bookingFee: (json['bookingFee'] as num?)?.toDouble() ?? 0,
        totalCharged: (json['totalCharged'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'JOD',
        status: json['status'] as String? ?? '',
        canCancel: json['canCancel'] as bool? ?? false,
        cancelledAt: DateTime.tryParse(json['cancelledAt'] as String? ?? ''),
        usedMinutes: json['usedMinutes'] as int? ?? 0,
        usedCost: (json['usedCost'] as num?)?.toDouble() ?? 0,
        refundAmount: (json['refundAmount'] as num?)?.toDouble() ?? 0,
        settledAt: DateTime.tryParse(json['settledAt'] as String? ?? ''),
        walletBalanceAfter: (json['walletBalanceAfter'] as num?)?.toDouble(),
        accessCode: json['accessCode'] as String?,
        isMetered: json['isMetered'] as bool? ?? false,
        isCharging: json['isCharging'] as bool? ?? false,
        awaitingDecision: json['awaitingDecision'] as bool? ?? false,
        chargedSeconds: json['chargedSeconds'] as int? ?? 0,
        batteryFull: json['batteryFull'] as bool? ?? false,
        canRate: json['canRate'] as bool? ?? false,
        myRating: Rating.maybe(json['myRating']),
      );
}


class CancelPreview {
  const CancelPreview({
    required this.usedMinutes,
    required this.usedCost,
    required this.refund,
    required this.feeKept,
  });

  final int usedMinutes;
  final double usedCost;
  final double refund;
  final double feeKept;
}
