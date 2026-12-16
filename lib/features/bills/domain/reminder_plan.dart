import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_utils.dart';
import 'bill.dart';

/// One local notification to schedule for a bill's next due date.
@immutable
class PlannedReminder {
  const PlannedReminder({required this.bill, required this.at, required this.daysBefore});

  final Bill bill;

  /// Local time the notification should appear.
  final DateTime at;

  /// Days between the reminder and the due date (0 = on the day).
  final int daysBefore;
}

/// Decides which reminders to schedule. Pure Dart so it can be tested
/// without the notification plugin.
abstract final class ReminderPlanner {
  /// Reminders are shown at this local hour.
  static const int hour = 9;

  /// For each active bill with a reminder, one notification at [hour]:00
  /// on the reminder day before its next due date.
  ///
  /// If that moment has already passed (for example, a bill added today
  /// that is due tomorrow with a 3-day reminder), the reminder moves to the
  /// next [hour]:00 that is still on or before the due date. Overdue bills
  /// and bills due today after [hour]:00 get no notification: reminders are
  /// planned whenever the app opens, so the user is already looking at them.
  static List<PlannedReminder> plan(List<Bill> bills, DateTime now) {
    final result = <PlannedReminder>[];
    for (final bill in bills) {
      final remind = bill.remindDaysBefore;
      if (!bill.isActive || remind == null) continue;
      final due = bill.nextDue;
      var at = DateTime(due.year, due.month, due.day - remind, hour);
      if (!at.isAfter(now)) {
        final todayAt = DateTime(now.year, now.month, now.day, hour);
        at = todayAt.isAfter(now) ? todayAt : DateTime(now.year, now.month, now.day + 1, hour);
      }
      final daysBefore = AppDates.daysBetween(at, due);
      if (daysBefore < 0) continue;
      result.add(PlannedReminder(bill: bill, at: at, daysBefore: daysBefore));
    }
    result.sort((a, b) => a.at.compareTo(b.at));
    return result;
  }
}
