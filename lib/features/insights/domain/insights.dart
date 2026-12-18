import 'package:material_ui/material_ui.dart';

import '../../../core/utils/budget_cycle.dart';
import '../../../core/utils/date_utils.dart';

/// One expense, as the insight engine sees it. Amounts are integer sen.
@immutable
class SpendRow {
  const SpendRow({
    required this.categoryId,
    required this.walletId,
    required this.amountSen,
    required this.at,
    this.note,
    this.fromBill = false,
    this.isDebt = false,
  });

  final int categoryId;
  final int walletId;
  final int amountSen;
  final DateTime at;
  final String? note;

  /// Recorded by paying a bill (already a bill, so never "found" again).
  final bool fromBill;

  /// A debt repayment: not everyday spending, left out of every insight.
  final bool isDebt;
}

/// A bill the user already has, so a repeating payment matching it is not suggested again.
@immutable
class KnownBill {
  const KnownBill({required this.name, required this.amountSen, required this.categoryId});

  final String name;
  final int amountSen;
  final int categoryId;
}

/// Something worth telling the user, worked out only from their own records on the phone.
@immutable
sealed class Insight {
  const Insight();

  /// Stable id, used to dismiss it. Ids that include a month come back next month.
  String get id;
}

/// Spending so far this budget month is well above what the user usually spends by this day.
final class UnusualSpending extends Insight {
  const UnusualSpending({
    required this.categoryId,
    required this.month,
    required this.spentSen,
    required this.usualSen,
  });

  /// Null for all spending together.
  final int? categoryId;
  final MonthKey month;
  final int spentSen;

  /// Average of the last [InsightEngine.historyMonths] budget months up to the same day.
  final int usualSen;

  /// Whole percent above usual, e.g. 45 for 145%.
  int get percentAbove => (spentSen - usualSen) * 100 ~/ usualSen;

  @override
  String get id => 'unusual:${categoryId ?? 'all'}:${month.year * 100 + month.month}';
}

/// The same payment (same note, amount and category) recorded in several recent months, but not
/// set up as a bill.
final class RecurringPayment extends Insight {
  const RecurringPayment({
    required this.name,
    required this.amountSen,
    required this.categoryId,
    required this.walletId,
    required this.usualDay,
    required this.months,
    required this.lastPaid,
    required this.missedSince,
  });

  /// The note as the user last wrote it.
  final String name;
  final int amountSen;
  final int categoryId;

  /// The wallet it was last paid from.
  final int walletId;

  /// Day of the month it is usually paid (1-31).
  final int usualDay;

  /// How many of the recent months it was paid in.
  final int months;
  final DateTime lastPaid;

  /// Set when this month's payment looks missed: the day it was usually paid by.
  final DateTime? missedSince;

  bool get looksMissed => missedSince != null;

  String get key => InsightEngine.normalise(name);

  @override
  String get id => looksMissed
      ? 'missed:$key:$amountSen:${missedSince!.year * 100 + missedSince!.month}'
      : 'recurring:$key:$amountSen';

  /// The first due date for a bill made from it: this month's day if not yet paid this month (so
  /// a missed payment shows as overdue), else next month's.
  DateTime nextDue(DateTime today) {
    final paidThisMonth = lastPaid.year == today.year && lastPaid.month == today.month;
    final month = paidThisMonth ? DateTime(today.year, today.month + 1) : DateTime(today.year, today.month);
    final last = DateTime(month.year, month.month + 1, 0).day;
    return DateTime(month.year, month.month, usualDay > last ? last : usualDay);
  }
}

/// A category spent on every recent month that has no budget yet.
final class BudgetSuggestion extends Insight {
  const BudgetSuggestion({required this.categoryId, required this.averageSen, required this.suggestedSen});

  final int categoryId;
  final int averageSen;

  /// The average rounded up to a tidy amount.
  final int suggestedSen;

  @override
  String get id => 'budget:$categoryId';
}

/// Works out insights. Pure Dart, integer sen, no I/O: the same records always give the same
/// insights, and nothing is sent anywhere.
abstract final class InsightEngine {
  /// Budget months compared against the current one.
  static const historyMonths = 3;

  /// Months searched for repeating payments.
  static const recurringMonths = 6;

  /// A repeating payment needs this many different months.
  static const recurringMinMonths = 3;

  /// Days after the usual day before a payment "looks missed".
  static const missedGraceDays = 3;

  /// Spending is unusual from this percent of usual...
  static const unusualPercent = 130;

  /// ...and when the difference is at least this percent of all usual spending by this day.
  static const unusualShareOfTotal = 5;

  /// Unusual spending is not judged in the first days of a month.
  static const unusualMinDays = 5;

  static const maxUnusual = 3;
  static const maxBudgetSuggestions = 3;

  /// The earliest moment the engine looks at, for loading records.
  static DateTime since(DateTime now, BudgetCycle cycle) {
    final byCycle = cycle.start(AppDates.addMonths(cycle.monthOf(now), -historyMonths));
    final byCalendar = DateTime(now.year, now.month - recurringMonths + 1);
    return byCycle.isBefore(byCalendar) ? byCycle : byCalendar;
  }

  static List<Insight> compute({
    required DateTime now,
    required BudgetCycle cycle,
    required List<SpendRow> expenses,
    required Set<int> budgetCategoryIds,
    required Set<int> eligibleCategoryIds,
    required List<KnownBill> bills,
  }) {
    final spending = [
      for (final e in expenses)
        if (!e.isDebt && !e.at.isAfter(now)) e,
    ];
    final recurring = _recurring(now, spending, bills);
    return [
      ...recurring.where((r) => r.looksMissed),
      ..._unusual(now, cycle, spending),
      ...recurring.where((r) => !r.looksMissed),
      ..._budgets(now, cycle, spending, budgetCategoryIds, eligibleCategoryIds),
    ];
  }

  // ---------------------------------------------------------------- unusual spending

  static List<UnusualSpending> _unusual(DateTime now, BudgetCycle cycle, List<SpendRow> rows) {
    final month = cycle.monthOf(now);
    final start = cycle.start(month);
    final days = AppDates.daysBetween(start, now) + 1;
    if (days < unusualMinDays) return const [];

    // The same number of days into each earlier budget month (never past its end).
    DateTime cutoff(MonthKey m) {
      final s = cycle.start(m);
      final c = DateTime(s.year, s.month, s.day + days);
      final e = cycle.end(m);
      return c.isAfter(e) ? e : c;
    }

    final current = <int, int>{};
    var currentTotal = 0;
    final past = <int, int>{};
    var pastTotal = 0;
    final monthsWithData = <int>{};
    final pastMonths = [for (var i = 1; i <= historyMonths; i++) AppDates.addMonths(month, -i)];

    for (final r in rows) {
      if (!r.at.isBefore(start)) {
        current[r.categoryId] = (current[r.categoryId] ?? 0) + r.amountSen;
        currentTotal += r.amountSen;
        continue;
      }
      for (var i = 0; i < pastMonths.length; i++) {
        final m = pastMonths[i];
        final s = cycle.start(m);
        if (r.at.isBefore(s) || !r.at.isBefore(cycle.end(m))) continue;
        monthsWithData.add(i);
        if (r.at.isBefore(cutoff(m))) {
          past[r.categoryId] = (past[r.categoryId] ?? 0) + r.amountSen;
          pastTotal += r.amountSen;
        }
      }
    }
    // Only compare once there are records in every earlier month.
    if (monthsWithData.length < historyMonths || pastTotal <= 0) return const [];

    final usualTotal = pastTotal ~/ historyMonths;
    bool unusual(int spent, int usual) =>
        usual > 0 &&
        spent * 100 >= usual * unusualPercent &&
        (spent - usual) * 100 >= usualTotal * unusualShareOfTotal;

    final found = <UnusualSpending>[
      for (final entry in current.entries)
        if (unusual(entry.value, (past[entry.key] ?? 0) ~/ historyMonths))
          UnusualSpending(
            categoryId: entry.key,
            month: month,
            spentSen: entry.value,
            usualSen: (past[entry.key] ?? 0) ~/ historyMonths,
          ),
    ]..sort((a, b) => (b.spentSen - b.usualSen).compareTo(a.spentSen - a.usualSen));
    final result = found.take(maxUnusual).toList();
    if (unusual(currentTotal, usualTotal)) {
      result.insert(
        0,
        UnusualSpending(categoryId: null, month: month, spentSen: currentTotal, usualSen: usualTotal),
      );
    }
    return result;
  }

  // ---------------------------------------------------------------- repeating payments

  /// Lower case, single spaces, no surrounding spaces.
  static String normalise(String text) => text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static List<RecurringPayment> _recurring(DateTime now, List<SpendRow> rows, List<KnownBill> bills) {
    final first = DateTime(now.year, now.month - recurringMonths + 1);
    final groups = <String, List<SpendRow>>{};
    for (final r in rows) {
      final note = r.note == null ? '' : normalise(r.note!);
      if (r.fromBill || note.isEmpty || r.at.isBefore(first)) continue;
      groups.putIfAbsent('$note\u0000${r.amountSen}\u0000${r.categoryId}', () => []).add(r);
    }
    final billNames = {for (final b in bills) normalise(b.name)};
    final billKeys = {for (final b in bills) '${b.categoryId}:${b.amountSen}'};
    final thisMonth = now.year * 12 + now.month;

    final found = <RecurringPayment>[];
    for (final list in groups.values) {
      list.sort((a, b) => a.at.compareTo(b.at));
      final months = {for (final r in list) r.at.year * 12 + r.at.month};
      if (months.length < recurringMinMonths) continue;
      // Still going: paid last month or this month.
      if (!months.contains(thisMonth) && !months.contains(thisMonth - 1)) continue;
      final last = list.last;
      if (billNames.contains(normalise(last.note!)) ||
          billKeys.contains('${last.categoryId}:${last.amountSen}')) {
        continue;
      }
      final days = [for (final r in list) r.at.day]..sort();
      final usualDay = days[days.length ~/ 2];
      DateTime? missed;
      if (!months.contains(thisMonth)) {
        final lastDay = DateTime(now.year, now.month + 1, 0).day;
        final due = DateTime(now.year, now.month, usualDay > lastDay ? lastDay : usualDay);
        if (AppDates.daysBetween(due, now) > missedGraceDays) missed = due;
      }
      found.add(
        RecurringPayment(
          name: last.note!.trim(),
          amountSen: last.amountSen,
          categoryId: last.categoryId,
          walletId: last.walletId,
          usualDay: usualDay,
          months: months.length,
          lastPaid: last.at,
          missedSince: missed,
        ),
      );
    }
    found.sort((a, b) {
      final c = b.amountSen.compareTo(a.amountSen);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
    return found;
  }

  // ---------------------------------------------------------------- budget suggestions

  static List<BudgetSuggestion> _budgets(
    DateTime now,
    BudgetCycle cycle,
    List<SpendRow> rows,
    Set<int> budgeted,
    Set<int> eligible,
  ) {
    final month = cycle.monthOf(now);
    final from = cycle.start(AppDates.addMonths(month, -historyMonths));
    final to = cycle.start(month);
    final totals = <int, int>{};
    final monthsSpent = <int, Set<int>>{};
    for (final r in rows) {
      if (r.at.isBefore(from) || !r.at.isBefore(to)) continue;
      if (budgeted.contains(r.categoryId) || !eligible.contains(r.categoryId)) continue;
      totals[r.categoryId] = (totals[r.categoryId] ?? 0) + r.amountSen;
      final m = cycle.monthOf(r.at);
      monthsSpent.putIfAbsent(r.categoryId, () => {}).add(m.year * 100 + m.month);
    }
    final found = <BudgetSuggestion>[
      for (final entry in totals.entries)
        if (monthsSpent[entry.key]!.length == historyMonths && entry.value > 0)
          BudgetSuggestion(
            categoryId: entry.key,
            averageSen: entry.value ~/ historyMonths,
            suggestedSen: tidyUp(entry.value ~/ historyMonths),
          ),
    ]..sort((a, b) => b.averageSen.compareTo(a.averageSen));
    return found.take(maxBudgetSuggestions).toList();
  }

  /// Rounds [sen] up to two significant whole units: 623.40 → 630, 1,234 → 1,300, 85 → 85.
  static int tidyUp(int sen) {
    final whole = (sen + 99) ~/ 100;
    if (whole <= 0) return 100;
    var step = 1;
    while (whole ~/ step >= 100) {
      step *= 10;
    }
    return ((whole + step - 1) ~/ step) * step * 100;
  }
}
