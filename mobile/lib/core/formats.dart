// How every screen writes money, dates and times of day, in one place so
// they all say it the same way.
//
// The names say which way the conversion goes:
//
//   minutesToClock24(600)      ->  "10:00"      رقم  ->  نص 24 ساعة
//   minutesToClock12(600)      ->  "10:00 am"   رقم  ->  نص 12 ساعة
//   clockToMinutes("10:00")    ->  600          نص   ->  رقم
//   dateTimeToClock(at)        ->  "13:05"      DateTime -> نص
//   dateTimeToClock12(at)      ->  "1:05 pm"    DateTime -> نص 12 ساعة
//
// A time of day is kept as minutes past midnight: 600 is 10:00, and
// minutesPerDay (1440) is the end of the day, written "24:00".
//
// Used by: the models in core/, station_formats.dart, owner_formats.dart,
// and every screen that shows money, a date or a time.
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];


///  9 ==> "Sep" 
String monthName(int month) => _months[month - 1];


/// "14 Sep 2026"
String dateOf(DateTime at) => '${at.day} ${monthName(at.month)} ${at.year}';


// 600  ==>  "10:00"
String minutesToClock24(int minutesPastMidnight) =>
    '${(minutesPastMidnight ~/ 60).toString().padLeft(2, '0')}:${(minutesPastMidnight % 60).toString().padLeft(2, '0')}';



//  "10:00" ==> 600  
int clockToMinutes(String? text, [int fallback = 0]) {
  final parts = (text ?? '').split(':');
  if (parts.length != 2) return fallback;

  final hours = int.tryParse(parts[0]);
  final minutes = int.tryParse(parts[1]);
  if (hours == null || minutes == null) return fallback;

  return hours * 60 + minutes;
}


// a DateTime of 13:05  ==>  "13:05"
String dateTimeToClock(DateTime at) => minutesToClock24(at.hour * 60 + at.minute);



// a DateTime of 15:14  ==>  "3:14 pm"
String dateTimeToClock12(DateTime at) => minutesToClock12(at.hour * 60 + at.minute);


// money(72.5 , "JOD")   ==>  "72.50 JOD"
String money(double amount, String currency) => '${amount.toStringAsFixed(2)} $currency';



// 24:00 = 1440
const int minutesPerDay = 24 * 60; 




bool openAllDay(int opensAtMinutes, int closesAtMinutes) =>
    opensAtMinutes == 0 && closesAtMinutes == minutesPerDay;



// hoursLabelOf(360, 1380) ==> Open 06:00 – 23:00
String hoursLabelOf(int opensAtMinutes, int closesAtMinutes, {bool prefix = true}) {
  if (openAllDay(opensAtMinutes, closesAtMinutes)) return 'Open all day';

  final range = '${minutesToClock24(opensAtMinutes)} – ${minutesToClock24(closesAtMinutes)}';

  return prefix ? 'Open $range' : range;
}


// 914  ==>  "3:14 pm"
String minutesToClock12(int minutesPastMidnight) {
  final hour24 = minutesPastMidnight ~/ 60;
  final minutes = minutesPastMidnight % 60;

  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final period = hour24 < 12 ? 'am' : 'pm';

  return '$hour12:${minutes.toString().padLeft(2, '0')} $period';
}


