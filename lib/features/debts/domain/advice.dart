import 'package:material_ui/material_ui.dart';

import 'debt.dart';
import 'payoff.dart';

/// A payment the user must make: a missed one, or one due soon.
@immutable
class RequiredPayment {
  const RequiredPayment({
    required this.status,
    required this.dueDate,
    required this.amountSen,
    required this.overdue,
  });

  final DebtStatus status;
  final DateTime dueDate;

  /// Still to pay; 0 when the debt has no payment amount set.
  final int amountSen;
  final bool overdue;
}

/// Extra money to put towards one debt this month.
@immutable
class ExtraPayment {
  const ExtraPayment({required this.status, required this.amountSen});

  final DebtStatus status;
  final int amountSen;
}

/// Why no extra payment is suggested.
enum NoExtraReason {
  /// The plan's extra monthly amount is zero.
  noBudget,

  /// Every open debt only takes its minimum (early-settlement penalties).
  allExcluded,

  /// Money in wallets does not cover required payments and upcoming bills.
  shortOfFunds,

  /// Funds cover required payments, but nothing is left over for extra.
  noRoom,
}

/// What to pay now, from the user's own records. Pure Dart, deterministic and offline.
@immutable
class RepaymentAdvice {
  const RepaymentAdvice({
    required this.required,
    required this.requiredSen,
    required this.essentialsSen,
    required this.availableSen,
    required this.shortfallSen,
    required this.target,
    this.extra,
    this.noExtraReason,
  });

  /// Missed payments first (oldest first), then payments due within the horizon by date.
  final List<RequiredPayment> required;
  final int requiredSen;

  /// Other bills due within the horizon.
  final int essentialsSen;
  final int availableSen;

  /// How much wallets fall short of required payments plus bills (0 when they cover them).
  final int shortfallSen;

  /// The debt the strategy puts extra money towards, whether or not money is free for it now.
  final DebtStatus? target;
  final ExtraPayment? extra;
  final NoExtraReason? noExtraReason;

  bool get hasOverdue => required.any((p) => p.overdue);
}

/// Builds [RepaymentAdvice].
///
/// Rules, in order:
/// 1. Every required minimum is listed: missed payments first, then those due within
///    [horizonDays]. Nothing is ever suggested in place of a required payment.
/// 2. If money in wallets ([availableSen]) does not cover the required payments plus other bills
///    due in the horizon ([essentialsSen]), the shortfall is reported and no extra is suggested.
/// 3. Otherwise extra money (at most the plan's [extraSen] and what is left after rule 2) goes
///    to the strategy's first debt that accepts extra payments, capped at what it still owes after
///    its required payment.
///
/// It never pays anything: the user records each payment they make.
abstract final class RepaymentAdvisor {
  static const int horizonDays = 30;

  static RepaymentAdvice advise({
    required List<DebtStatus> debts,
    required PayoffStrategy strategy,
    required int extraSen,
    required int availableSen,
    required int essentialsSen,
    required DateTime today,
  }) {
    final day = DateTime(today.year, today.month, today.day);
    final horizon = DateTime(day.year, day.month, day.day + horizonDays);
    final open = debts.where((s) => s.isOpen && !s.debt.isLent && s.outstandingSen > 0).toList();

    final required = <RequiredPayment>[];
    for (final s in open) {
      final due = s.due;
      if (due == null) continue;
      if (due.isOverdue) {
        required.add(
          RequiredPayment(status: s, dueDate: due.overdueSince!, amountSen: due.overdueSen, overdue: true),
        );
      }
      if (!due.nextDue.isAfter(horizon)) {
        var amount = due.nextAmountSen ?? 0;
        // Never ask for more than is owed once the missed payments are counted.
        final left = s.outstandingSen - (due.isOverdue ? due.overdueSen : 0);
        if (amount > left) amount = left < 0 ? 0 : left;
        if (amount > 0 || due.nextAmountSen == null) {
          required.add(RequiredPayment(status: s, dueDate: due.nextDue, amountSen: amount, overdue: false));
        }
      }
    }
    required.sort((a, b) {
      if (a.overdue != b.overdue) return a.overdue ? -1 : 1;
      final byDate = a.dueDate.compareTo(b.dueDate);
      return byDate != 0 ? byDate : a.status.debt.id.compareTo(b.status.debt.id);
    });
    final requiredSen = required.fold(0, (sum, p) => sum + p.amountSen);
    final available = availableSen < 0 ? 0 : availableSen;
    final essentials = essentialsSen < 0 ? 0 : essentialsSen;
    final need = requiredSen + essentials;
    final shortfall = need > available ? need - available : 0;

    // The strategy's target: the first debt in its order that accepts extra payments.
    final plans = [for (final s in open) ?PlanDebt.fromStatus(s)];
    final candidates = [
      for (final s in open)
        if (s.debt.extraAllowed)
          plans.firstWhere(
            (p) => p.id == s.debt.id,
            orElse: () => PlanDebt(
              id: s.debt.id,
              balanceSen: s.outstandingSen,
              paymentSen: 0,
              sortRateBp: s.debt.rateBp,
              priority: s.debt.priority,
            ),
          ),
    ];
    final byId = {for (final s in open) s.debt.id: s};
    final ordered = PayoffPlanner.order(candidates, strategy);
    final target = ordered.isEmpty ? null : byId[ordered.first.id];

    NoExtraReason? reason;
    ExtraPayment? extra;
    if (open.isNotEmpty && candidates.isEmpty) {
      reason = NoExtraReason.allExcluded;
    } else if (shortfall > 0) {
      reason = NoExtraReason.shortOfFunds;
    } else if (extraSen <= 0) {
      reason = NoExtraReason.noBudget;
    } else if (target != null) {
      final room = available - need;
      final targetRequired = required
          .where((p) => p.status.debt.id == target.debt.id)
          .fold(0, (sum, p) => sum + p.amountSen);
      final owedAfter = target.outstandingSen - targetRequired;
      var amount = extraSen;
      if (room < amount) amount = room;
      if (owedAfter < amount) amount = owedAfter;
      if (amount > 0) {
        extra = ExtraPayment(status: target, amountSen: amount);
      } else {
        reason = NoExtraReason.noRoom;
      }
    }
    return RepaymentAdvice(
      required: required,
      requiredSen: requiredSen,
      essentialsSen: essentials,
      availableSen: available,
      shortfallSen: shortfall,
      target: target,
      extra: extra,
      noExtraReason: extra == null ? reason : null,
    );
  }
}
