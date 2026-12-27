
import '../../core/formats.dart';

/// 6707.04 becomes "6,707.04": two decimals, a comma every three digits.
String amount(double value) {
  final fixed = value.abs().toStringAsFixed(2);
  final whole = fixed.substring(0, fixed.length - 3);
  final grouped = StringBuffer();

  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) grouped.write(',');
    grouped.write(whole[i]);
  }

  return '${value < 0 ? '-' : ''}$grouped${fixed.substring(fixed.length - 3)}';
}

/// "1 – 14 Sep 2026", or just "1 Sep 2026" on the first day of a month.
String dayRange(DateTime from, DateTime to) {
  final end = dateOf(to);

  if (from.year == to.year && from.month == to.month) {
    return from.day == to.day ? end : '${from.day} – $end';
  }

  return '${dateOf(from)} – $end';
}

/// "1 booking", "50 bookings"
String bookingsLabel(int count) => count == 1 ? '1 booking' : '$count bookings';
