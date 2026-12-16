import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_utils.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/finance_summary.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../transactions/domain/transaction_type.dart';

/// Quick choices for the report period.
enum ReportPreset { thisMonth, lastMonth, last3Months, last6Months, thisYear, lastYear, custom }

/// A span of calendar days: [start] inclusive, [end] exclusive, both at local
/// midnight.
@immutable
class DateRange {
  DateRange(DateTime start, DateTime end)
    : start = AppDates.startOfDay(start),
      end = AppDates.startOfDay(end) {
    if (!this.end.isAfter(this.start)) throw ArgumentError('A range needs at least one day');
  }

  /// The days from [first] to [last], both included.
  factory DateRange.days(DateTime first, DateTime last) =>
      DateRange(first, DateTime(last.year, last.month, last.day + 1));

  final DateTime start;
  final DateTime end;

  /// The last day in the range.
  DateTime get lastDay => DateTime(end.year, end.month, end.day - 1);

  int get days => AppDates.daysBetween(start, end);

  bool get isWholeMonths => start.day == 1 && end.day == 1;

  int get months => (end.year * 12 + end.month) - (start.year * 12 + start.month);

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  /// The same length of time just before this one: the previous calendar
  /// months for whole-month ranges, otherwise the same number of days.
  DateRange get previous {
    if (isWholeMonths) return DateRange(DateTime(start.year, start.month - months), start);
    return DateRange(DateTime(start.year, start.month, start.day - days), start);
  }

  static DateRange forPreset(ReportPreset preset, DateTime now) {
    final month = DateTime(now.year, now.month);
    return switch (preset) {
      ReportPreset.thisMonth || ReportPreset.custom => DateRange(month, DateTime(now.year, now.month + 1)),
      ReportPreset.lastMonth => DateRange(DateTime(now.year, now.month - 1), month),
      ReportPreset.last3Months => DateRange(
        DateTime(now.year, now.month - 2),
        DateTime(now.year, now.month + 1),
      ),
      ReportPreset.last6Months => DateRange(
        DateTime(now.year, now.month - 5),
        DateTime(now.year, now.month + 1),
      ),
      ReportPreset.thisYear => DateRange(DateTime(now.year), DateTime(now.year + 1)),
      ReportPreset.lastYear => DateRange(DateTime(now.year - 1), DateTime(now.year)),
    };
  }

  @override
  bool operator ==(Object other) => other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// Narrows a report to one wallet, one type or one category.
@immutable
class ReportFilter {
  const ReportFilter({this.walletId, this.type});

  static const none = ReportFilter();

  final int? walletId;
  final TransactionType? type;

  bool get isEmpty => walletId == null && type == null;

  @override
  bool operator ==(Object other) => other is ReportFilter && other.walletId == walletId && other.type == type;

  @override
  int get hashCode => Object.hash(walletId, type);
}

enum ReportGranularity { day, month }

/// Income and spending in one day or month of a report.
@immutable
class ReportBucket {
  const ReportBucket({required this.start, required this.incomeSen, required this.expenseSen});

  final DateTime start;
  final int incomeSen;
  final int expenseSen;

  int get netSen => incomeSen - expenseSen;
}

/// Everything a report shows, worked out in Dart from the transactions in
/// [range] (local calendar days; integer sen).
class Report {
  Report({
    required this.range,
    required this.transactions,
    required DateTime today,
    this.previous,
    this.filter = ReportFilter.none,
  }) : today = AppDates.startOfDay(today);

  final DateRange range;
  final ReportFilter filter;

  TransactionType? get filterType => filter.type;

  /// Newest first, already filtered.
  final List<MoneyTransaction> transactions;
  final DateTime today;

  /// Totals of the period before, for comparison.
  final PeriodTotals? previous;

  late final int incomeSen = _sum(TransactionType.income);
  late final int expenseSen = _sum(TransactionType.expense);

  int get netSen => incomeSen - expenseSen;

  bool get isEmpty => transactions.isEmpty;

  /// Share of income kept, in whole percent (negative when spending more
  /// than earned). Null without income.
  int? get savingsRatePercent => incomeSen == 0 ? null : netSen * 100 ~/ incomeSen;

  /// Days so far in the range: all of a past range, up to today in the
  /// current one, at least 1.
  int get elapsedDays {
    if (!today.isBefore(range.end)) return range.days;
    if (today.isBefore(range.start)) return 1;
    return AppDates.daysBetween(range.start, today) + 1;
  }

  int get averageDailyExpenseSen => expenseSen ~/ elapsedDays;

  late final MoneyTransaction? largestExpense = () {
    MoneyTransaction? best;
    for (final t in transactions) {
      if (t.type == TransactionType.expense && (best == null || t.amountSen > best.amountSen)) best = t;
    }
    return best;
  }();

  /// Change in spending against [previous], in whole percent. Null when
  /// there was no spending before.
  int? get expenseChangePercent {
    final before = previous?.expenseSen ?? 0;
    if (before == 0) return null;
    return (expenseSen - before) * 100 ~/ before;
  }

  ReportGranularity get granularity => range.days <= 31 ? ReportGranularity.day : ReportGranularity.month;

  /// One bucket per day (ranges up to 31 days) or per month, oldest first.
  late final List<ReportBucket> buckets = () {
    final days = granularity == ReportGranularity.day;
    final starts = <DateTime>[];
    var cursor = days ? range.start : DateTime(range.start.year, range.start.month);
    while (cursor.isBefore(range.end)) {
      starts.add(cursor);
      cursor = days
          ? DateTime(cursor.year, cursor.month, cursor.day + 1)
          : DateTime(cursor.year, cursor.month + 1);
    }
    final income = List<int>.filled(starts.length, 0);
    final expense = List<int>.filled(starts.length, 0);
    for (final t in transactions) {
      final i = days
          ? AppDates.daysBetween(range.start, AppDates.startOfDay(t.occurredAt))
          : (t.occurredAt.year * 12 + t.occurredAt.month) - (starts.first.year * 12 + starts.first.month);
      if (i < 0 || i >= starts.length) continue;
      if (t.type == TransactionType.income) {
        income[i] += t.amountSen;
      } else {
        expense[i] += t.amountSen;
      }
    }
    return [
      for (var i = 0; i < starts.length; i++)
        ReportBucket(start: starts[i], incomeSen: income[i], expenseSen: expense[i]),
    ];
  }();

  /// Running net (income minus spending) at the end of each bucket.
  late final List<int> cashFlow = () {
    var running = 0;
    return [for (final b in buckets) running += b.netSen];
  }();

  /// Totals per category for [type], largest first.
  List<CategoryTotal> categoryTotals(TransactionType type) {
    final totals = <int, int>{};
    final categories = <int, Category>{};
    for (final t in transactions) {
      if (t.type != type) continue;
      totals[t.category.id] = (totals[t.category.id] ?? 0) + t.amountSen;
      categories[t.category.id] = t.category;
    }
    final list = [
      for (final e in totals.entries) CategoryTotal(category: categories[e.key]!, totalSen: e.value),
    ]..sort((a, b) => b.totalSen.compareTo(a.totalSen));
    return list;
  }

  int _sum(TransactionType type) =>
      transactions.where((t) => t.type == type).fold(0, (sum, t) => sum + t.amountSen);
}
