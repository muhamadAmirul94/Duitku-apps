import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import 'debt.dart';

/// Flat-rate loan arithmetic as used for Malaysian hire purchase and
/// personal loans: interest = principal x annual rate x years, added up
/// front and repaid in equal monthly instalments. Integer sen throughout.
abstract final class FlatLoan {
  /// Total interest, rounded to the nearest sen. The product is taken in
  /// [BigInt] so large amounts in small-unit currencies cannot overflow.
  static int totalInterest({required int principalSen, required int rateBp, required int months}) =>
      ((BigInt.from(principalSen) * BigInt.from(rateBp) * BigInt.from(months) + BigInt.from(60000)) ~/
              BigInt.from(120000))
          .toInt();

  static int totalPayable({required int principalSen, required int rateBp, required int months}) =>
      principalSen + totalInterest(principalSen: principalSen, rateBp: rateBp, months: months);

  /// Monthly instalment, rounded up to the sen (to the whole unit for
  /// currencies without decimals); the last one is smaller.
  static int instalment({required int principalSen, required int rateBp, required int months}) {
    final total = totalPayable(principalSen: principalSen, rateBp: rateBp, months: months);
    return Money.roundUpToUnit((total + months - 1) ~/ months);
  }

  /// Still owed after [paid] instalments.
  static int remaining({
    required int principalSen,
    required int rateBp,
    required int months,
    required int paid,
  }) {
    final total = totalPayable(principalSen: principalSen, rateBp: rateBp, months: months);
    final left = total - instalment(principalSen: principalSen, rateBp: rateBp, months: months) * paid;
    return left < 0 ? 0 : left;
  }
}

/// Interest for one month on [balanceSen] at an annual [rateBp], rounded to
/// the nearest sen.
int monthlyInterest(int balanceSen, int rateBp) => (balanceSen * rateBp + 60000) ~/ 120000;

enum PayoffStrategy {
  /// Smallest balance first: quick wins.
  snowball('snowball'),

  /// Highest interest rate first: least interest paid.
  avalanche('avalanche');

  const PayoffStrategy(this.dbValue);

  final String dbValue;

  static PayoffStrategy fromDb(String? value) =>
      values.firstWhere((s) => s.dbValue == value, orElse: () => PayoffStrategy.avalanche);
}

/// One debt as the payoff simulation sees it.
@immutable
class PlanDebt {
  const PlanDebt({
    required this.id,
    required this.balanceSen,
    required this.paymentSen,
    this.rateBp = 0,
    this.startOffset = 0,
  });

  /// The debt's simulation input, or null if it cannot be planned: money
  /// owed to the user, nothing left to pay, or no monthly payment set.
  static PlanDebt? fromStatus(DebtStatus status) {
    final debt = status.debt;
    final payment = debt.paymentSen;
    if (debt.isLent || status.outstandingSen <= 0 || payment == null || payment <= 0) return null;
    return PlanDebt(
      id: debt.id,
      balanceSen: status.outstandingSen,
      paymentSen: payment,
      rateBp: debt.accruesInterest ? debt.rateBp : 0,
      startOffset: status.paidThisMonth ? 1 : 0,
    );
  }

  final int id;
  final int balanceSen;

  /// Minimum monthly payment.
  final int paymentSen;

  /// Annual rate charged monthly on the balance; 0 when interest is already
  /// included in the balance (flat-rate instalments) or there is none.
  final int rateBp;

  /// 1 when this month's payment has already been made.
  final int startOffset;
}

/// One month of a single debt's projected repayment.
@immutable
class ScheduleRow {
  const ScheduleRow({
    required this.index,
    required this.paymentSen,
    required this.interestSen,
    required this.balanceAfterSen,
  });

  /// Months from the start month (0 = the start month).
  final int index;
  final int paymentSen;
  final int interestSen;
  final int balanceAfterSen;
}

@immutable
class PayoffResult {
  const PayoffResult({
    required this.finished,
    required this.months,
    required this.totalInterestSen,
    required this.totalPaidSen,
    required this.payoffIndex,
    required this.rows,
  });

  /// False when some debt is not repaid within [PayoffPlanner.maxMonths]
  /// (usually because its payment does not cover the interest).
  final bool finished;

  /// Months until everything is repaid, counting the start month.
  final int months;
  final int totalInterestSen;
  final int totalPaidSen;

  /// For each repaid debt id, the month index of its last payment.
  final Map<int, int> payoffIndex;

  /// Month-by-month rows, when requested for a single debt.
  final List<ScheduleRow> rows;
}

/// Simulates repaying debts month by month, in integer sen.
///
/// Each month: interest is added to balances that accrue it, every debt gets
/// its minimum payment (from its start month), and with [rollover] the rest
/// of the monthly budget (all minimums plus [extraSen]) goes to the debts in
/// [PayoffStrategy] order. Payments freed by repaid debts roll over to the
/// next one. Without rollover, each debt just gets its own payment.
abstract final class PayoffPlanner {
  /// 50 years.
  static const int maxMonths = 600;

  // Balances beyond this mean the payment never covers the interest.
  static const int _runaway = 100000000000000;

  static List<PlanDebt> order(List<PlanDebt> debts, PayoffStrategy strategy) {
    final sorted = [...debts];
    sorted.sort((a, b) {
      if (strategy == PayoffStrategy.avalanche) {
        final byRate = b.rateBp.compareTo(a.rateBp);
        if (byRate != 0) return byRate;
      }
      final byBalance = a.balanceSen.compareTo(b.balanceSen);
      return byBalance != 0 ? byBalance : a.id.compareTo(b.id);
    });
    return sorted;
  }

  static PayoffResult simulate(
    List<PlanDebt> debts, {
    PayoffStrategy strategy = PayoffStrategy.avalanche,
    int extraSen = 0,
    bool rollover = true,
    bool recordRows = false,
  }) {
    final ordered = order(debts, strategy);
    final balance = [for (final d in ordered) d.balanceSen];
    final payoff = <int, int>{};
    final rows = <ScheduleRow>[];
    var interestTotal = 0;
    var paidTotal = 0;

    for (var i = 0; i < ordered.length; i++) {
      if (balance[i] <= 0) payoff[ordered[i].id] = -1;
    }

    for (var month = 0; month < maxMonths; month++) {
      if (payoff.length == ordered.length) break;
      var budget = extraSen;
      final paidNow = List<int>.filled(ordered.length, 0);
      final interestNow = List<int>.filled(ordered.length, 0);

      for (var i = 0; i < ordered.length; i++) {
        final d = ordered[i];
        if (month >= d.startOffset) budget += d.paymentSen;
        if (balance[i] <= 0) continue;
        final interest = monthlyInterest(balance[i], d.rateBp);
        balance[i] += interest;
        interestNow[i] = interest;
        interestTotal += interest;
        if (balance[i] > _runaway) return _result(false, month + 1, interestTotal, paidTotal, payoff, rows);
      }
      // Minimum payments.
      for (var i = 0; i < ordered.length; i++) {
        final d = ordered[i];
        if (balance[i] <= 0 || month < d.startOffset) continue;
        final pay = d.paymentSen < balance[i] ? d.paymentSen : balance[i];
        balance[i] -= pay;
        paidNow[i] += pay;
        budget -= pay;
      }
      // Extra and rolled-over payments, in strategy order.
      if (rollover) {
        for (var i = 0; i < ordered.length && budget > 0; i++) {
          if (balance[i] <= 0) continue;
          final pay = budget < balance[i] ? budget : balance[i];
          balance[i] -= pay;
          paidNow[i] += pay;
          budget -= pay;
        }
      }
      for (var i = 0; i < ordered.length; i++) {
        paidTotal += paidNow[i];
        final id = ordered[i].id;
        if (balance[i] <= 0 && !payoff.containsKey(id)) payoff[id] = month;
      }
      if (recordRows && ordered.length == 1) {
        rows.add(
          ScheduleRow(
            index: month,
            paymentSen: paidNow[0],
            interestSen: interestNow[0],
            balanceAfterSen: balance[0],
          ),
        );
      }
    }

    final finished = payoff.length == ordered.length;
    final last = payoff.values.fold(-1, (a, b) => a > b ? a : b);
    return _result(finished, finished ? last + 1 : maxMonths, interestTotal, paidTotal, payoff, rows);
  }

  static PayoffResult _result(
    bool finished,
    int months,
    int interest,
    int paid,
    Map<int, int> payoff,
    List<ScheduleRow> rows,
  ) => PayoffResult(
    finished: finished,
    months: months,
    totalInterestSen: interest,
    totalPaidSen: paid,
    payoffIndex: {
      for (final e in payoff.entries)
        if (e.value >= 0) e.key: e.value,
    },
    rows: rows,
  );

  /// Projection for one debt at its own monthly payment, or null when it
  /// cannot be planned.
  static PayoffResult? forDebt(DebtStatus status) {
    final plan = PlanDebt.fromStatus(status);
    if (plan == null) return null;
    return simulate([plan], rollover: false, recordRows: true);
  }
}
