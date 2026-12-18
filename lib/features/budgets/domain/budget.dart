import 'package:material_ui/material_ui.dart';

import '../../../core/utils/budget_cycle.dart';
import '../../../core/utils/date_utils.dart';
import '../../transactions/domain/category.dart';

/// A monthly spending limit, either for one expense category or, when
/// [category] is null, for all expenses (the overall budget).
///
/// The same [amountSen] applies to every month from [startMonth] onwards.
@immutable
class Budget {
  const Budget({
    required this.id,
    required this.category,
    required this.amountSen,
    required this.rollover,
    required this.startMonth,
  });

  final int id;
  final Category? category;
  final int amountSen;

  /// When true, what is left (or overspent) each month is carried into the
  /// next month's limit.
  final bool rollover;
  final MonthKey startMonth;

  bool get isOverall => category == null;

  bool appliesTo(MonthKey month) => BudgetMonths.encode(month) >= BudgetMonths.encode(startMonth);
}

/// Values for creating or editing a budget.
@immutable
class BudgetDraft {
  const BudgetDraft({required this.categoryId, required this.amountSen, required this.rollover});

  /// Null for the overall budget.
  final int? categoryId;
  final int amountSen;
  final bool rollover;
}

enum BudgetLevel {
  /// Under 80% used.
  onTrack,

  /// 80% or more used, not over the limit.
  warning,

  /// Spending is above the limit.
  over,
}

/// A budget's position in a given month. All values are integer sen.
@immutable
class BudgetStatus {
  const BudgetStatus({
    required this.budget,
    required this.month,
    required this.carrySen,
    required this.spentSen,
    this.cycle = BudgetCycle.calendar,
  });

  static const int warningPercent = 80;

  final Budget budget;
  final MonthKey month;

  /// Amount carried in from earlier months (negative after overspending).
  /// Always 0 when rollover is off.
  final int carrySen;
  final int spentSen;

  /// The budget month [month] names: from the 1st, or from the user's chosen start day.
  final BudgetCycle cycle;

  /// The limit for this month including any carry-over.
  int get limitSen => budget.amountSen + carrySen;

  /// Left to spend; negative when over the limit.
  int get remainingSen => limitSen - spentSen;

  BudgetLevel get level {
    if (spentSen > limitSen) return BudgetLevel.over;
    if (limitSen <= 0) return spentSen > 0 ? BudgetLevel.over : BudgetLevel.warning;
    // Integer comparison of spent/limit >= 80% without division.
    if (spentSen * 100 >= limitSen * warningPercent) return BudgetLevel.warning;
    return BudgetLevel.onTrack;
  }

  /// Whole percent used (0 when nothing spent), for display.
  int get percentUsed {
    if (spentSen <= 0) return 0;
    if (limitSen <= 0) return 100;
    return spentSen * 100 ~/ limitSen;
  }

  /// Fraction for progress bars, clamped to 0..1. Display only.
  double get progress =>
      limitSen <= 0 ? (spentSen > 0 ? 1 : 0) : (spentSen / limitSen).clamp(0, 1).toDouble();

  /// How much can be spent per day for the rest of the budget month, counting
  /// [today]. Null when the month is not current or nothing is left.
  int? dailyAllowanceSen(DateTime today) {
    if (cycle.monthOf(today) != month || remainingSen <= 0) return null;
    return remainingSen ~/ cycle.daysLeft(today);
  }

  int daysLeftInMonth(DateTime today) => cycle.daysLeft(today);
}

abstract final class BudgetMonths {
  static int encode(MonthKey m) => m.year * 100 + m.month;

  static MonthKey decode(int value) => (year: value ~/ 100, month: value % 100);

  /// Computes a budget's status for [month].
  ///
  /// [spentByMonth] maps encoded months to the amount spent against this
  /// budget. With rollover, the carry for each month is the previous month's
  /// limit (including its own carry) minus what was spent, starting at 0 in
  /// the budget's first month.
  static BudgetStatus status(
    Budget budget,
    MonthKey month,
    Map<int, int> spentByMonth, {
    BudgetCycle cycle = BudgetCycle.calendar,
  }) {
    var carry = 0;
    if (budget.rollover) {
      var m = budget.startMonth;
      while (encode(m) < encode(month)) {
        carry = budget.amountSen + carry - (spentByMonth[encode(m)] ?? 0);
        m = AppDates.addMonths(m, 1);
      }
    }
    return BudgetStatus(
      budget: budget,
      month: month,
      carrySen: carry,
      spentSen: spentByMonth[encode(month)] ?? 0,
      cycle: cycle,
    );
  }
}
