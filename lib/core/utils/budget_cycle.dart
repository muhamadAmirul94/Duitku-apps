import 'package:material_ui/material_ui.dart';

import 'date_utils.dart';

/// A budget month that starts on [startDay] (1 to 28) instead of the 1st, for people paid on a fixed
/// day. Each cycle is named after the calendar month holding most of its days: a cycle starting on
/// the 1st to the 15th is named after the month it starts in (10 Mar – 9 Apr is March), a later
/// start day after the next month (25 Mar – 24 Apr is April).
@immutable
class BudgetCycle {
  const BudgetCycle(this.startDay) : assert(startDay >= 1 && startDay <= maxStartDay);

  static const maxStartDay = 28;
  static const calendar = BudgetCycle(1);

  final int startDay;

  bool get isCalendar => startDay == 1;

  /// First moment of the cycle named [month].
  DateTime start(MonthKey month) =>
      DateTime(month.year, startDay <= 15 ? month.month : month.month - 1, startDay);

  /// Exclusive end: the start of the next cycle.
  DateTime end(MonthKey month) => start(AppDates.addMonths(month, 1));

  /// The cycle that [date] falls in.
  MonthKey monthOf(DateTime date) {
    final m = AppDates.monthOf(date);
    if (date.isBefore(start(m))) return AppDates.addMonths(m, -1);
    if (!date.isBefore(end(m))) return AppDates.addMonths(m, 1);
    return m;
  }

  /// Whole days from [today] (counted) to the end of its cycle.
  int daysLeft(DateTime today) => AppDates.daysBetween(today, end(monthOf(today)));

  @override
  bool operator ==(Object other) => other is BudgetCycle && other.startDay == startDay;

  @override
  int get hashCode => startDay.hashCode;
}
