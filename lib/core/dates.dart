/// Calendar dates stay in local time; persisted days never include a UTC offset.
abstract final class PlannerDates {
  static const months = [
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
  static const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static DateTime day(DateTime date) =>
      DateTime(date.year, date.month, date.day);
  static DateTime month(DateTime date) => DateTime(date.year, date.month);
  static DateTime addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);
  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  static bool sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;
  static DateTime weekStart(DateTime date) => addDays(date, 1 - date.weekday);
  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  static String monthLabel(DateTime date) =>
      '${months[date.month - 1]} ${date.year}';
  static String shortDate(DateTime date) =>
      '${months[date.month - 1].substring(0, 3)} ${date.day}';
  static String time(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
  static String duration(int minutes) => minutes < 60
      ? '${minutes}m'
      : '${minutes ~/ 60}h${minutes % 60 == 0 ? '' : ' ${minutes % 60}m'}';
}
