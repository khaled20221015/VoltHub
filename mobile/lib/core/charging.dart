import 'dart:math' as math;
import 'formats.dart';
import 'rating.dart';


class ChargingSession {
  const ChargingSession({
    // Booking
    required this.bookingId,
    required this.chargerName,
    required this.bayLabel,
    required this.start,
    required this.end,
    required this.status,
    // Charging        
    required this.isCharging,
    required this.isRunning,
    required this.chargedSeconds, // // Actual charging seconds
    required this.energyKWh,
    required this.billableMinutes,
    // Battery
    required this.batteryPercent,
    required this.batteryFullSeconds,
    required this.batteryFull,

    // Money 
    required this.spent, // = Energy × price
    required this.estimatedCost,
    required this.bookingFee,
    required this.totalCharged,
    required this.refundIfEndedNow, 
    required this.walletBalanceAfter,
    required this.refundAmount,

    // ESP32
    required this.boardOnline,
    required this.led,
    // Cable
    required this.awaitingDecision,
    required this.disconnectedAt,

    required this.powerKw,
    required this.pricePerKWh,
    required this.currency,    
    required this.serverNow,
    required this.isLive,
    required this.isMetered,
    required this.durationBookingMinutes,
    required this.estimatedEnergyKWh,
    required this.messageUnderBattery,
    required this.endedAt,
    required this.cancelledAt,
    required this.usedMinutes,
    required this.usedCost,
    required this.settledAt,
    this.canRate = false,
    this.myRating,
  });

  final int bookingId;

  final String chargerName;
  final String bayLabel;

  final String? led;

  final double powerKw;
  final double pricePerKWh;
  final String currency;

  final DateTime start;
  final DateTime end;

  final DateTime serverNow;

  /// "Confirmed", "Completed" or "Cancelled".
  final String status;



  /* 
  Booking:
  15:30 → 17:00
  now:
  15:00
  isLive = true
  isRunning = false
  */
  final bool isLive;
  final bool isRunning;


  final bool isMetered;

  final bool isCharging;

  final int chargedSeconds;

  /// Energy (kWh) = Power (kW) × charged hours.
  final double energyKWh;

  /// Energy × price per kWh, in JOD: the money meter.
  final double spent;

  /// Charged seconds as whole minutes, rounded up: what is actually paid for.
  final int billableMinutes;


  final int durationBookingMinutes;
  final double estimatedEnergyKWh;
  final double estimatedCost;
  final double bookingFee;
  final double totalCharged;

  /// What would go back to the wallet if the driver stopped right now.
  final double refundIfEndedNow;

  final bool awaitingDecision;

  final DateTime? disconnectedAt;

  /// The one line under the battery: charging, paused, waiting for the code.
  final String messageUnderBattery; 

  final int batteryPercent;

  // The API decides it: 300 seconds = 5 minutes
  final int batteryFullSeconds; 


  final bool boardOnline;





  // ---------------------------------------------------------------------------
  // Once it is over
  // ---------------------------------------------------------------------------

  /// between ==> Start session AND End session 
  final DateTime? endedAt;

  final bool batteryFull;
  // before Start session
  final DateTime? cancelledAt;

  // After session 
  final int usedMinutes;
  final double usedCost;
  final double refundAmount;

  final DateTime? settledAt;


  final double? walletBalanceAfter;

  /// The receipt offers "Rate this station" while this is true.
  final bool canRate;

  /// The driver's rating of the station for this booking, once given.
  final Rating? myRating;





  // ---------------------------------------------------------------------------
  // Getters:
  // ---------------------------------------------------------------------------

  bool get isFinished => !isLive;

  bool get wasEndedByDriver => endedAt != null && !batteryFull;

  double get _chargingPaid => settledAt != null ? usedCost : spent;

  double get totalPaid => ((_chargingPaid * 100).round() + (bookingFee * 100).round()) / 100;

  String get chargingTimeLabel => _duration(chargedSeconds);

  String get powerLabel => '${powerKw.toStringAsFixed(powerKw % 1 == 0 ? 0 : 1)} kW';

  String get energyLabel => '${energyKWh.toStringAsFixed(3)} kWh';


  static String _duration(int seconds) {
    if (seconds < 60) return '${seconds}s';

    final minutes = seconds ~/ 60;
    if (minutes < 60) return '${minutes}m ${(seconds % 60).toString().padLeft(2, '0')}s';

    return '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}m';
  }


  ChargingSession tick(Duration sinceSync) {
    if (!isCharging || sinceSync <= Duration.zero) return this;

    final timeRemaining = end.difference(serverNow);
    if (timeRemaining <= Duration.zero) return this;

    final ahead = sinceSync < timeRemaining ? sinceSync : timeRemaining;
    final seconds = chargedSeconds + ahead.inSeconds;

    if (seconds == chargedSeconds) return this;

    // Energy = Power × Time in hours
    final energy = double.parse((powerKw * (seconds / 3600)).toStringAsFixed(3));

    return copyWith(
      chargedSeconds: seconds,
      energyKWh: energy,
      spent: ((energy * pricePerKWh) * 100).round() / 100,
      billableMinutes: math.min(durationBookingMinutes, (seconds / 60).ceil()),
      batteryPercent: batteryFullSeconds <= 0
          ? 0
          : math.min(100, seconds * 100 ~/ batteryFullSeconds),
    );
  }

  ChargingSession copyWith({
    int? chargedSeconds,
    double? energyKWh,
    double? spent,
    int? billableMinutes,
    int? batteryPercent,
  }) =>
      ChargingSession(
        bookingId: bookingId,
        chargerName: chargerName,
        bayLabel: bayLabel,
        led: led,
        powerKw: powerKw,
        pricePerKWh: pricePerKWh,
        currency: currency,
        start: start,
        end: end,
        serverNow: serverNow,
        status: status,
        isLive: isLive,
        isRunning: isRunning,
        isMetered: isMetered,
        isCharging: isCharging,
        chargedSeconds: chargedSeconds ?? this.chargedSeconds,
        energyKWh: energyKWh ?? this.energyKWh,
        spent: spent ?? this.spent,
        billableMinutes: billableMinutes ?? this.billableMinutes,
        durationBookingMinutes: durationBookingMinutes,
        estimatedEnergyKWh: estimatedEnergyKWh,
        estimatedCost: estimatedCost,
        bookingFee: bookingFee,
        totalCharged: totalCharged,
        refundIfEndedNow: refundIfEndedNow,
        awaitingDecision: awaitingDecision,
        disconnectedAt: disconnectedAt,
        messageUnderBattery: messageUnderBattery,
        batteryPercent: batteryPercent ?? this.batteryPercent,
        batteryFullSeconds: batteryFullSeconds,
        boardOnline: boardOnline,
        endedAt: endedAt,
        batteryFull: batteryFull,
        cancelledAt: cancelledAt,
        usedMinutes: usedMinutes,
        usedCost: usedCost,
        refundAmount: refundAmount,
        settledAt: settledAt,
        walletBalanceAfter: walletBalanceAfter,
        canRate: canRate,
        myRating: myRating,
      );

  factory ChargingSession.fromJson(Map<String, dynamic> json) => ChargingSession(
        bookingId: json['bookingId'] as int? ?? 0,
        chargerName: json['chargerName'] as String? ?? '',
        bayLabel: json['bayLabel'] as String? ?? '',
        led: json['led'] as String?,
        powerKw: (json['powerKw'] as num?)?.toDouble() ?? 0,
        pricePerKWh: (json['pricePerKWh'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'JOD',
        start: DateTime.tryParse(json['startAt'] as String? ?? '') ?? DateTime(2000),
        end: DateTime.tryParse(json['endAt'] as String? ?? '') ?? DateTime(2000),
        serverNow: DateTime.tryParse(json['serverNow'] as String? ?? '') ?? DateTime.now(),
        status: json['status'] as String? ?? '',
        isLive: json['isLive'] as bool? ?? false,
        isRunning: json['isRunning'] as bool? ?? false,
        isMetered: json['isMetered'] as bool? ?? false,
        isCharging: json['isCharging'] as bool? ?? false,
        chargedSeconds: json['chargedSeconds'] as int? ?? 0,
        energyKWh: (json['energyKWh'] as num?)?.toDouble() ?? 0,
        spent: (json['spent'] as num?)?.toDouble() ?? 0,
        billableMinutes: json['billableMinutes'] as int? ?? 0,
        durationBookingMinutes: json['durationMinutes'] as int? ?? 0,
        estimatedEnergyKWh: (json['estimatedEnergyKWh'] as num?)?.toDouble() ?? 0,
        estimatedCost: (json['estimatedCost'] as num?)?.toDouble() ?? 0,
        bookingFee: (json['bookingFee'] as num?)?.toDouble() ?? 0,
        totalCharged: (json['totalCharged'] as num?)?.toDouble() ?? 0,
        refundIfEndedNow: (json['refundIfEndedNow'] as num?)?.toDouble() ?? 0,
        awaitingDecision: json['awaitingDecision'] as bool? ?? false,
        disconnectedAt: DateTime.tryParse(json['disconnectedAt'] as String? ?? ''),
        messageUnderBattery: json['message'] as String? ?? '',
        batteryPercent: json['batteryPercent'] as int? ?? 0,
        // Never zero: the battery divides by it.
        batteryFullSeconds: (json['batteryFullSeconds'] as int? ?? 300) > 0
            ? json['batteryFullSeconds'] as int? ?? 300
            : 300,
        boardOnline: json['boardOnline'] as bool? ?? false,
        endedAt: DateTime.tryParse(json['endedAt'] as String? ?? ''),
        batteryFull: json['batteryFull'] as bool? ?? false,
        cancelledAt: DateTime.tryParse(json['cancelledAt'] as String? ?? ''),
        usedMinutes: json['usedMinutes'] as int? ?? 0,
        usedCost: (json['usedCost'] as num?)?.toDouble() ?? 0,
        refundAmount: (json['refundAmount'] as num?)?.toDouble() ?? 0,
        settledAt: DateTime.tryParse(json['settledAt'] as String? ?? ''),
        walletBalanceAfter: (json['walletBalanceAfter'] as num?)?.toDouble(),
        canRate: json['canRate'] as bool? ?? false,
        myRating: Rating.maybe(json['myRating']),
      );

  /// "16:00 – 17:00"
  String get bookingTimeLabel => '${dateTimeToClock(start)} – ${dateTimeToClock(end)}';
}
