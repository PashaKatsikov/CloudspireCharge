/// Calendar-day helpers. Everything the app stores is keyed by `yyyy-MM-dd`
/// in local time so the data stays readable and timezone-stable offline.
abstract final class DayKey {
  static String of(DateTime date) {
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static DateTime parse(String key) {
    final List<String> parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static DateTime today() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String todayKey() => of(today());

  static int daysBetween(DateTime from, DateTime to) => DateTime(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime(from.year, from.month, from.day)).inDays;

  static const List<String> weekdayShort = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> weekdayLetter = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  static const List<String> monthName = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String pretty(DateTime date) =>
      '${weekdayShort[date.weekday - 1]}, ${monthName[date.month - 1]} ${date.day}';

  /// Monday of the ISO week that contains [day], at local midnight.
  static DateTime weekStart(DateTime day) {
    final DateTime noon = DateTime(day.year, day.month, day.day);
    return noon.subtract(Duration(days: noon.weekday - 1));
  }

  static String weekKey(DateTime day) => of(weekStart(day));

  static String monthLabel(DateTime date) =>
      '${monthName[date.month - 1]} ${date.year}';

  static String clockLabel(int minutesOfDay) {
    final int h = minutesOfDay ~/ 60;
    final int m = minutesOfDay % 60;
    final String suffix = h < 12 ? 'AM' : 'PM';
    final int display = h % 12 == 0 ? 12 : h % 12;
    return '$display:${m.toString().padLeft(2, '0')} $suffix';
  }
}
