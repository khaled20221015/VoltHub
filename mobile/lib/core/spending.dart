// My Spending 

/* 
A booking still running counts its whole estimated cost, 
because that is what is out of the wallet right now; 
once it is settled only the kept part counts, because the rest went back.
*/

import 'formats.dart';

class DriverSpending {
  const DriverSpending({
    required this.currency,
    required this.today,
    required this.thisWeek,
    required this.thisMonth,
    required this.weekStart,
    required this.monthStart,
    required this.days,
    required this.stations,
    required this.monthCharging,
    required this.monthFees,
    required this.monthRefunded,
    required this.monthSessions,
    required this.monthEnergyKWh,
  });

  final String currency;

  final double today;
  final double thisWeek;
  final double thisMonth;

  final DateTime weekStart;
  final DateTime monthStart;

  final List<DaySpend> days;

  final List<StationSpend> stations;

  final double monthCharging;
  final double monthFees;
  final double monthRefunded;
  final int monthSessions;
  final double monthEnergyKWh;


  List<DaySpend> lastDays(int count) =>
      days.length <= count ? days : days.sublist(days.length - count);

  bool get isEmpty => days.every((day) => day.spent == 0);

  double averagePerActiveDay(List<DaySpend> window) {
    final active = window.where((day) => day.spent > 0).toList();
    if (active.isEmpty) return 0;

    final total = active.fold<int>(0, (sum, day) => sum + (day.spent * 100).round());

    return (total / active.length).round() / 100;
  }



  DaySpend? busiest(List<DaySpend> window) {
    DaySpend? best;
    for (final day in window) {
      if (day.spent > 0 && (best == null || day.spent > best.spent)) best = day;
    }
    return best;
  }

  static DateTime _stringToDateTime(String? text) =>
      DateTime.tryParse(text ?? '') ?? DateTime(2000);




  factory DriverSpending.fromJson(Map<String, dynamic> json) => DriverSpending(
        currency: json['currency'] as String? ?? 'JOD',
        today: (json['today'] as num?)?.toDouble() ?? 0,
        thisWeek: (json['thisWeek'] as num?)?.toDouble() ?? 0,
        thisMonth: (json['thisMonth'] as num?)?.toDouble() ?? 0,
        weekStart: _stringToDateTime(json['weekStart'] as String?),
        monthStart: _stringToDateTime(json['monthStart'] as String?),
        days: (json['days'] as List? ?? const [])
            .map((e) => DaySpend.fromJson(e as Map<String, dynamic>))
            .toList(),
        stations: (json['stations'] as List? ?? const [])
            .map((e) => StationSpend.fromJson(e as Map<String, dynamic>))
            .toList(),
        monthCharging: (json['monthCharging'] as num?)?.toDouble() ?? 0,
        monthFees: (json['monthFees'] as num?)?.toDouble() ?? 0,
        monthRefunded: (json['monthRefunded'] as num?)?.toDouble() ?? 0,
        monthSessions: json['monthSessions'] as int? ?? 0,
        monthEnergyKWh: (json['monthEnergyKWh'] as num?)?.toDouble() ?? 0,
      );
}


class DaySpend {
  const DaySpend({
    required this.date,
    required this.spent,
    required this.charging,
    required this.fees,
    required this.sessions,
    required this.energyKWh,
  });

  final DateTime date;

  final double spent;

  final double charging;

  final double fees;

  final int sessions;

  final double energyKWh;

  String get label => dateOf(date);

  String get initial => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];

  factory DaySpend.fromJson(Map<String, dynamic> json) => DaySpend(
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime(2000),
        spent: (json['spent'] as num?)?.toDouble() ?? 0,
        charging: (json['charging'] as num?)?.toDouble() ?? 0,
        fees: (json['fees'] as num?)?.toDouble() ?? 0,
        sessions: json['sessions'] as int? ?? 0,
        energyKWh: (json['energyKWh'] as num?)?.toDouble() ?? 0,
      );
}


class StationSpend {
  const StationSpend({
    required this.chargerId,
    required this.name,
    required this.spent,
    required this.sessions,
  });

  final int chargerId;
  final String name;
  final double spent;
  final int sessions;

  factory StationSpend.fromJson(Map<String, dynamic> json) => StationSpend(
        chargerId: json['chargerId'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        spent: (json['spent'] as num?)?.toDouble() ?? 0,
        sessions: json['sessions'] as int? ?? 0,
      );
}
