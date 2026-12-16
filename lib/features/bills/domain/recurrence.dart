/// How often a bill repeats.
enum Frequency {
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly');

  const Frequency(this.dbValue);

  final String dbValue;

  static Frequency fromDb(String value) =>
      Frequency.values.firstWhere((f) => f.dbValue == value, orElse: () => Frequency.monthly);
}

/// Occurrence dates of a repeating schedule. Pure date arithmetic on local
/// calendar days; no times or time zones.
abstract final class Recurrence {
  /// The [index]th occurrence (0 = [start]) of a schedule repeating every
  /// [interval] units of [frequency].
  ///
  /// Monthly and yearly schedules keep the start's day of month, clamped to
  /// the length of shorter months: a bill starting on 31 January falls on
  /// 28 or 29 February and on 31 March again.
  static DateTime occurrence(DateTime start, Frequency frequency, int interval, int index) {
    final step = interval * index;
    switch (frequency) {
      case Frequency.weekly:
        return DateTime(start.year, start.month, start.day + 7 * step);
      case Frequency.monthly:
        final first = DateTime(start.year, start.month + step);
        return DateTime(first.year, first.month, _clampDay(first.year, first.month, start.day));
      case Frequency.yearly:
        final year = start.year + step;
        return DateTime(year, start.month, _clampDay(year, start.month, start.day));
    }
  }

  static int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  static int _clampDay(int year, int month, int day) {
    final max = daysInMonth(year, month);
    return day > max ? max : day;
  }
}
