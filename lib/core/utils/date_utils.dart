/// Calendar helpers. All dates are local device time and are stored in the
/// database as milliseconds since epoch.
typedef MonthKey = ({int year, int month});

abstract final class AppDates {
  static MonthKey monthOf(DateTime date) => (year: date.year, month: date.month);

  static MonthKey currentMonth() => monthOf(DateTime.now());

  static DateTime startOfMonth(MonthKey key) => DateTime(key.year, key.month);

  /// Exclusive end of the month (start of the next month).
  static DateTime endOfMonth(MonthKey key) => DateTime(key.year, key.month + 1);

  static MonthKey addMonths(MonthKey key, int delta) {
    final date = DateTime(key.year, key.month + delta);
    return (year: date.year, month: date.month);
  }

  static DateTime startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

  static bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// Calendar date as `yyyymmdd`, e.g. 20261225. Used for due dates, which
  /// are days rather than instants.
  static int dateKey(DateTime date) => date.year * 10000 + date.month * 100 + date.day;

  static DateTime fromDateKey(int key) => DateTime(key ~/ 10000, key ~/ 100 % 100, key % 100);

  /// Whole calendar days from [from] to [to] (negative when [to] is earlier).
  /// Uses UTC dates so daylight-saving changes cannot shift the count.
  static int daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}
