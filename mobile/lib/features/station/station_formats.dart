import '../../core/formats.dart';


const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];


String dayChipLabel(DateTime today, int offset) {
  if (offset == 0) return 'Today';
  if (offset == 1) return 'Tomorrow';

  final day = DateTime(today.year, today.month, today.day + offset);
  return '${_weekdays[day.weekday - 1]} ${day.day}';
}

String dayInSentence(DateTime today, int offset) => switch (offset) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'on ${dayChipLabel(today, offset)}',
    };

/// "Tue 15 Sep 2026"
String fullDate(DateTime day) =>
    '${_weekdays[day.weekday - 1]} ${dateOf(day)}';

// 15 ==> "15 min",  60 ==> "1 h",  90 ==> "1 h 30 min".
String durationLabel(int minutes) {
  if (minutes < 60) return '$minutes min';

  final hours = minutes ~/ 60;
  final rest = minutes % 60;

  return rest == 0 ? '$hours h' : '$hours h $rest min';
}
