import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_utils.dart';
import '../../bills/domain/bill.dart';
import '../../bills/domain/recurrence.dart';
import '../../debts/domain/debt.dart';

/// Where a scheduled amount in the forecast comes from.
enum FlowSource { bill, income, debt }

/// A known amount on a known day: a bill, a repeating income or a debt payment.
@immutable
class ScheduledFlow {
  const ScheduledFlow({
    required this.date,
    required this.amountSen,
    required this.isIncome,
    required this.name,
    required this.source,
    this.overdue = false,
    this.id,
  });

  /// A calendar day (midnight); overdue amounts are placed on today.
  final DateTime date;

  /// Always positive; [isIncome] gives the direction.
  final int amountSen;
  final bool isIncome;
  final String name;
  final FlowSource source;

  /// Already due and not yet paid.
  final bool overdue;

  /// The bill or debt id, for opening it.
  final int? id;

  int get signedSen => isIncome ? amountSen : -amountSen;
}

/// Everyday money in and out over a recent window, excluding bills, debt repayments and transfers.
@immutable
class EverydayFlow {
  const EverydayFlow({required this.spendSen, required this.incomeSen, required this.days});

  static const none = EverydayFlow(spendSen: 0, incomeSen: 0, days: 0);

  final int spendSen;
  final int incomeSen;

  /// The number of days the totals cover; 0 when there is too little history to use.
  final int days;

  bool get isAvailable => days > 0;

  /// Expected everyday spending over [n] days, in integer sen.
  int spendOver(int n) => days == 0 ? 0 : spendSen * n ~/ days;

  /// Expected everyday income over [n] days, in integer sen.
  int incomeOver(int n) => days == 0 ? 0 : incomeSen * n ~/ days;
}

/// The expected balance of spendable wallets for each of the next [Forecast.maxDays] days.
@immutable
class Forecast {
  const Forecast({
    required this.today,
    required this.startSen,
    required this.balances,
    required this.flows,
    required this.baseline,
  });

  static const int maxDays = 90;
  static const List<int> horizons = [30, 60, 90];

  final DateTime today;

  /// Today's balance of active cash, bank, e-wallet and other wallets (not credit cards).
  final int startSen;

  /// Expected balance at the end of day `i` from today (index 0 = today), [maxDays] + 1 entries.
  final List<int> balances;

  /// Scheduled amounts within [maxDays], in date order.
  final List<ScheduledFlow> flows;
  final EverydayFlow baseline;

  int balanceAt(int day) => balances[day.clamp(0, maxDays)];

  /// The lowest expected balance within [days] and the first day it is reached.
  ({int day, int sen}) lowest(int days) {
    var day = 0;
    for (var i = 1; i <= days && i < balances.length; i++) {
      if (balances[i] < balances[day]) day = i;
    }
    return (day: day, sen: balances[day]);
  }

  /// The first day within [days] the balance is expected to be below zero, or null.
  int? firstBelowZero(int days) {
    for (var i = 0; i <= days && i < balances.length; i++) {
      if (balances[i] < 0) return i;
    }
    return null;
  }

  DateTime dateOf(int day) => DateTime(today.year, today.month, today.day + day);

  List<ScheduledFlow> flowsWithin(int days) {
    final end = dateOf(days);
    return [
      for (final f in flows)
        if (!f.date.isAfter(end)) f,
    ];
  }

  int scheduledInSen(int days) =>
      flowsWithin(days).where((f) => f.isIncome).fold(0, (sum, f) => sum + f.amountSen);

  int scheduledOutSen(int days) =>
      flowsWithin(days).where((f) => !f.isIncome).fold(0, (sum, f) => sum + f.amountSen);
}

/// Builds the cash-flow forecast. Pure Dart, integer sen, deterministic.
///
/// Expected balance on day d = today's spendable balance + scheduled amounts up to day d (bills,
/// repeating income, debt payments with a due schedule, overdue amounts on today) + everyday
/// income − everyday spending, each spread evenly from the last [baselineDays] days of records.
/// Nothing is paid or changed; the result is an estimate.
abstract final class ForecastEngine {
  /// How far back everyday spending and income are averaged.
  static const int baselineDays = 90;

  /// Less history than this and everyday spending is left out (shown as an assumption).
  static const int minBaselineDays = 14;

  /// Due dates of one schedule followed at most this many times (weekly over 90 days is 14).
  static const int _maxPerSchedule = 120;

  /// The start of the everyday window for [today].
  static DateTime baselineFrom(DateTime today) => DateTime(today.year, today.month, today.day - baselineDays);

  /// The window everyday totals are divided by: [baselineDays], or the days since the first
  /// record when that is shorter; 0 when shorter than [minBaselineDays].
  static int baselineWindow({required DateTime today, required DateTime? firstRecord}) {
    if (firstRecord == null) return 0;
    final days = AppDates.daysBetween(AppDates.startOfDay(firstRecord), AppDates.startOfDay(today));
    if (days < minBaselineDays) return 0;
    return days < baselineDays ? days : baselineDays;
  }

  static Forecast compute({
    required DateTime now,
    required int startSen,
    required List<Bill> bills,
    required List<DebtStatus> debts,
    required EverydayFlow baseline,
  }) {
    final today = AppDates.startOfDay(now);
    final end = DateTime(today.year, today.month, today.day + Forecast.maxDays);
    final flows = <ScheduledFlow>[
      for (final b in bills) ...billFlows(b, today: today, end: end),
      for (final d in debts) ...debtFlows(d, today: today, end: end),
    ]..sort((a, b) => a.date.compareTo(b.date));

    final perDay = List<int>.filled(Forecast.maxDays + 1, 0);
    for (final f in flows) {
      final day = AppDates.daysBetween(today, f.date).clamp(0, Forecast.maxDays);
      perDay[day] += f.signedSen;
    }
    final balances = List<int>.filled(Forecast.maxDays + 1, 0);
    var scheduled = 0;
    for (var d = 0; d <= Forecast.maxDays; d++) {
      scheduled += perDay[d];
      // Today's everyday spending is already in the balance; it starts tomorrow.
      balances[d] = startSen + scheduled + baseline.incomeOver(d) - baseline.spendOver(d);
    }
    return Forecast(today: today, startSen: startSen, balances: balances, flows: flows, baseline: baseline);
  }

  /// The due dates of an active bill up to [end]; an overdue one is placed on today.
  static List<ScheduledFlow> billFlows(Bill bill, {required DateTime today, required DateTime end}) {
    if (!bill.isActive || bill.amountSen <= 0) return const [];
    final source = bill.isIncome
        ? FlowSource.income
        : (bill.debtId != null ? FlowSource.debt : FlowSource.bill);
    final result = <ScheduledFlow>[];
    for (var i = bill.nextIndex; i < bill.nextIndex + _maxPerSchedule; i++) {
      final due = Recurrence.occurrence(bill.startDate, bill.frequency, bill.interval, i);
      if (due.isAfter(end)) break;
      final overdue = due.isBefore(today);
      result.add(
        ScheduledFlow(
          date: overdue ? today : due,
          amountSen: bill.amountSen,
          isIncome: bill.isIncome,
          name: bill.name,
          source: source,
          overdue: overdue,
          id: bill.id,
        ),
      );
    }
    return result;
  }

  /// Payments still due on a debt the user owes, never more than is outstanding. Debts reminded
  /// by a bill are left out (the bill is counted instead), as are archived and settled debts and
  /// those without a payment amount or due schedule.
  static List<ScheduledFlow> debtFlows(DebtStatus status, {required DateTime today, required DateTime end}) {
    final debt = status.debt;
    final due = status.due;
    final schedule = debt.schedule;
    final payment = debt.paymentSen;
    if (debt.isLent || debt.isArchived || status.reminderBillId != null) return const [];
    if (due == null || schedule == null || payment == null || payment <= 0) return const [];
    var left = status.outstandingSen;
    final result = <ScheduledFlow>[];
    void add(DateTime date, int sen, {bool overdue = false}) {
      final amount = sen < left ? sen : left;
      if (amount <= 0) return;
      left -= amount;
      result.add(
        ScheduledFlow(
          date: date,
          amountSen: amount,
          isIncome: false,
          name: debt.name,
          source: FlowSource.debt,
          overdue: overdue,
          id: debt.id,
        ),
      );
    }

    if (due.overdueSen > 0) add(today, due.overdueSen, overdue: true);
    if (due.nextDue.isAfter(end)) return result;
    add(due.nextDue, due.nextAmountSen ?? payment);
    var i = schedule.lastIndexOnOrBefore(due.nextDue) + 1;
    for (var n = 0; n < _maxPerSchedule && left > 0; n++, i++) {
      final date = schedule.at(i);
      if (date.isAfter(end)) break;
      if (!date.isAfter(due.nextDue)) continue;
      add(date, payment);
    }
    return result;
  }
}
