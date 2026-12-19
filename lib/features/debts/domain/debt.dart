import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../bills/domain/recurrence.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../wallets/domain/wallet.dart';

/// Whether the user owes the money or is owed it.
enum DebtDirection {
  borrowed('borrowed'),
  lent('lent');

  const DebtDirection(this.dbValue);

  final String dbValue;

  /// The transaction type of a repayment: money out for a debt the user
  /// owes, money in for one owed to them.
  TransactionType get repaymentType => this == borrowed ? TransactionType.expense : TransactionType.income;

  /// The transaction type when the money first changes hands.
  TransactionType get loanType => this == borrowed ? TransactionType.income : TransactionType.expense;

  static DebtDirection fromDb(String value) => values.firstWhere((d) => d.dbValue == value);
}

enum DebtKind {
  ptptn('ptptn'),
  car('car'),
  home('home'),
  personal('personal'),
  creditCard('credit_card'),
  bnpl('bnpl'),
  person('person'),
  business('business'),
  other('other');

  const DebtKind(this.dbValue);

  final String dbValue;

  /// Kinds offered for money owed to the user.
  static const lentKinds = [person, other];

  /// The repayment plan suggested for a new debt of this kind.
  DebtPlan get defaultPlan => switch (this) {
    ptptn || car || personal || bnpl || business => DebtPlan.instalment,
    home || creditCard => DebtPlan.reducing,
    person || other => DebtPlan.flexible,
  };

  /// Loans between people: by default the borrowed money is recorded in a
  /// wallet when the debt is added.
  bool get isPersonal => this == person;

  static DebtKind fromDb(String value) => values.firstWhere((k) => k.dbValue == value, orElse: () => other);
}

/// How a debt is repaid, which decides how interest is handled.
enum DebtPlan {
  /// Fixed monthly instalments with flat-rate interest added up front
  /// (hire purchase, personal loans, PTPTN, BNPL). A 0% rate is interest-free.
  instalment('instalment'),

  /// Interest charged monthly on the remaining balance (credit cards, home
  /// loans).
  reducing('reducing'),

  /// No interest and no fixed schedule (family and friends).
  flexible('flexible');

  const DebtPlan(this.dbValue);

  final String dbValue;

  static DebtPlan fromDb(String value) => values.firstWhere((p) => p.dbValue == value);
}

/// A debt or loan. Balances are tracked in MyBudgetly; nothing connects to a
/// bank, and interest is never added to the balance automatically.
@immutable
class Debt {
  const Debt({
    required this.id,
    required this.direction,
    required this.kind,
    required this.name,
    required this.plan,
    required this.balanceSen,
    required this.originalSen,
    required this.balanceAt,
    required this.rateBp,
    required this.principalSen,
    required this.termMonths,
    required this.paymentSen,
    required this.dueDay,
    required this.category,
    required this.wallet,
    required this.cardWallet,
    required this.creditLimitSen,
    this.creditor,
    this.typeLabel,
    this.note,
    this.frequency = Frequency.monthly,
    this.interval = 1,
    this.firstDue,
    this.extraAllowed = true,
    this.priority,
    this.isArchived = false,
    this.isIslamic = false,
  });

  static const int maxNameLength = 40;
  static const int maxCreditorLength = 60;
  static const int maxTypeLabelLength = 30;
  static const int maxNoteLength = 500;
  static const int maxTermMonths = 600;

  /// 100% a year, in basis points.
  static const int maxRateBp = 10000;

  final int id;
  final DebtDirection direction;
  final DebtKind kind;
  final String name;
  final DebtPlan plan;

  /// Amount owed at [balanceAt]; null when [cardWallet] supplies the balance.
  final int? balanceSen;

  /// Amount owed when tracking began (for progress); null with [cardWallet].
  final int? originalSen;
  final DateTime balanceAt;

  /// Annual interest rate in basis points (350 = 3.50%). Flat for
  /// [DebtPlan.instalment], on the balance for [DebtPlan.reducing].
  final int rateBp;

  /// Amount borrowed, for [DebtPlan.instalment].
  final int? principalSen;
  final int? termMonths;

  /// Monthly instalment or planned monthly payment.
  final int? paymentSen;

  /// Day of the month payments are due (1-31; short months use their last day).
  final int? dueDay;

  /// Category for repayments (an expense category when borrowed, income when lent).
  final Category category;

  /// Wallet repayments are usually paid from or received into.
  final Wallet wallet;

  /// A credit-card wallet whose balance is this debt.
  final Wallet? cardWallet;
  final int? creditLimitSen;

  /// Who the money is owed to (bank, lender, person).
  final String? creditor;

  /// The user's own name for a debt of kind [DebtKind.other].
  final String? typeLabel;
  final String? note;

  /// How often [paymentSen] is due.
  final Frequency frequency;
  final int interval;

  /// First due date of a schedule that is not "every month on [dueDay]".
  final DateTime? firstDue;

  /// False for loans with early-settlement penalties: the planner pays only the minimum.
  final bool extraAllowed;

  /// Order for the manual payoff strategy (0 first); null goes last.
  final int? priority;
  final bool isArchived;

  /// Islamic financing: shown with profit-rate wording instead of interest. The maths is the same.
  final bool isIslamic;

  bool get isLent => direction == DebtDirection.lent;

  bool get followsCard => cardWallet != null;

  /// Whether interest accrues on the balance each month.
  bool get accruesInterest => plan == DebtPlan.reducing && rateBp > 0;

  /// The due dates of this debt, or null when it has none (money lent, or no due day or date set).
  PaymentSchedule? get schedule {
    if (isLent) return null;
    final first = firstDue;
    if (first != null) return PaymentSchedule(anchor: first, frequency: frequency, interval: interval);
    final day = dueDay;
    if (day == null) return null;
    // 2000-01 has 31 days, so the anchor keeps any due day; later months clamp it.
    return PaymentSchedule(anchor: DateTime(2000, 1, day), frequency: Frequency.monthly, interval: interval);
  }

  /// [paymentSen] spread over a month (weekly payments x 52 / 12, and so on), rounded up to the
  /// unit; null without a payment.
  int? get monthlyPaymentSen {
    final p = paymentSen;
    if (p == null) return null;
    return monthlyEquivalent(p, frequency, interval);
  }

  /// [sen] due every [interval] [frequency] units, as a monthly amount rounded up.
  static int monthlyEquivalent(int sen, Frequency frequency, int interval) {
    final (num, den) = switch (frequency) {
      Frequency.weekly => (52, 12 * interval),
      Frequency.monthly => (1, interval),
      Frequency.yearly => (1, 12 * interval),
    };
    return Money.roundUpToUnit((sen * num + den - 1) ~/ den);
  }

  @override
  bool operator ==(Object other) => other is Debt && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A debt with what is still owed and the state of this month's payment.
@immutable
class DebtStatus {
  const DebtStatus({
    required this.debt,
    required this.outstandingSen,
    required this.paidThisMonth,
    this.reminderBillId,
    this.due,
  });

  final Debt debt;

  /// Never negative.
  final int outstandingSen;

  /// Whether this month's payment is done: a repayment was recorded this
  /// month, or the balance was entered this month after the due day.
  final bool paidThisMonth;

  /// Active bill that reminds the user to pay, if any.
  final int? reminderBillId;

  /// Next and missed due dates; null without a schedule, when settled or archived.
  final DueState? due;

  DebtState get state {
    if (debt.isArchived) return DebtState.archived;
    if (isSettled) return DebtState.settled;
    final d = due;
    if (d != null && d.isOverdue) return DebtState.overdue;
    if (d != null && d.dueToday) return DebtState.dueToday;
    return DebtState.active;
  }

  /// Not archived and not settled.
  bool get isOpen => !debt.isArchived && !isSettled;

  /// Fully repaid. A card that follows a wallet is never settled: it can be
  /// used again.
  bool get isSettled => !debt.followsCard && outstandingSen == 0;

  /// Remaining instalments at the current payment (rounded up), or null without a payment.
  int? get remainingInstalments {
    final p = debt.paymentSen;
    if (p == null || p <= 0 || debt.followsCard) return null;
    return (outstandingSen + p - 1) ~/ p;
  }

  /// Repaid since tracking began, for progress bars.
  int get repaidSen {
    final original = debt.originalSen;
    if (original == null) return 0;
    return (original - outstandingSen).clamp(0, original);
  }
}

/// Values for creating a debt or editing one. The amount owed is set when a
/// debt is created and changed later only with "Update balance".
@immutable
class DebtDraft {
  const DebtDraft({
    required this.direction,
    required this.kind,
    required this.name,
    required this.plan,
    required this.categoryId,
    required this.walletId,
    this.balanceSen,
    this.rateBp = 0,
    this.principalSen,
    this.termMonths,
    this.paidInstalments = 0,
    this.paymentSen,
    this.dueDay,
    this.cardWalletId,
    this.creditLimitSen,
    this.originalSen,
    this.creditor,
    this.typeLabel,
    this.note,
    this.frequency = Frequency.monthly,
    this.interval = 1,
    this.firstDue,
    this.extraAllowed = true,
    this.islamic = false,
  });

  final DebtDirection direction;
  final DebtKind kind;
  final String name;
  final DebtPlan plan;
  final int categoryId;
  final int walletId;

  /// Amount owed now, for reducing and flexible plans.
  final int? balanceSen;
  final int rateBp;

  /// Instalment plans: amount borrowed, term and instalments already paid.
  final int? principalSen;
  final int? termMonths;
  final int paidInstalments;

  /// Planned monthly payment (ignored for instalment plans, which compute it).
  final int? paymentSen;
  final int? dueDay;
  final int? cardWalletId;
  final int? creditLimitSen;

  /// The amount first borrowed, for reducing and flexible plans; at least [balanceSen]. Null uses
  /// [balanceSen]. Set only when the debt is created.
  final int? originalSen;
  final String? creditor;
  final String? typeLabel;
  final String? note;
  final Frequency frequency;
  final int interval;

  /// Required unless payments are due every month on [dueDay].
  final DateTime? firstDue;
  final bool extraAllowed;

  /// Islamic financing (profit-rate wording); see [Debt.isIslamic].
  final bool islamic;
}

/// When creating a debt, optionally record the money changing hands now.
@immutable
class LoanRecord {
  const LoanRecord({required this.walletId, required this.occurredAt});

  final int walletId;
  final DateTime occurredAt;
}

enum DebtState { active, dueToday, overdue, settled, archived }

/// Due dates repeating from [anchor]. Pure calendar arithmetic (see [Recurrence]).
@immutable
class PaymentSchedule {
  const PaymentSchedule({required this.anchor, required this.frequency, required this.interval});

  final DateTime anchor;
  final Frequency frequency;
  final int interval;

  DateTime at(int index) => Recurrence.occurrence(anchor, frequency, interval, index);

  /// Index of the last due date on or before [day] (a calendar day), or -1 before the first.
  int lastIndexOnOrBefore(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    if (d.isBefore(anchor)) return -1;
    var i = switch (frequency) {
      Frequency.weekly => d.difference(anchor).inDays ~/ (7 * interval),
      Frequency.monthly => ((d.year - anchor.year) * 12 + d.month - anchor.month) ~/ interval,
      Frequency.yearly => (d.year - anchor.year) ~/ interval,
    };
    // The estimate is within one step (DST days, clamped month ends); correct it.
    while (i > 0 && at(i).isAfter(d)) {
      i--;
    }
    while (!at(i + 1).isAfter(d)) {
      i++;
    }
    return i;
  }
}

/// A recorded repayment, as due tracking sees it.
@immutable
class RepaymentEvent {
  const RepaymentEvent(this.at, this.amountSen);

  final DateTime at;
  final int amountSen;
}

/// Where a debt stands against its due dates.
@immutable
class DueState {
  const DueState({
    required this.nextDue,
    required this.nextAmountSen,
    required this.today,
    this.overdueSince,
    this.overdueCount = 0,
    this.overdueSen = 0,
  });

  /// The earliest due date on or after today that is not yet paid.
  final DateTime nextDue;

  /// Still to pay for [nextDue]; null when the debt has no payment amount.
  final int? nextAmountSen;
  final DateTime today;

  /// The earliest missed due date, when any payment is overdue.
  final DateTime? overdueSince;
  final int overdueCount;

  /// Still to pay for the missed due dates (0 when the debt has no payment amount).
  final int overdueSen;

  bool get isOverdue => overdueSince != null;

  bool get dueToday => !isOverdue && nextDue == today;

  /// Days from today to [nextDue].
  int get daysUntilNext => DateTime.utc(
    nextDue.year,
    nextDue.month,
    nextDue.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
}

/// Matches recorded repayments to due dates. Pure Dart.
///
/// Repayments, oldest first, fill due dates earliest first. A repayment counts only towards a due
/// date whose period has started (the previous due date is before the repayment), so a late
/// payment clears what is overdue, a partial payment leaves the rest due, and paying more than
/// required goes to the balance instead of skipping the next due date. Due dates on or before the
/// day the balance was last set are taken as already handled, and only about the last 13 months
/// are checked.
abstract final class DueTracker {
  static const int lookbackDays = 400;

  static DueState? evaluate({
    required PaymentSchedule schedule,
    required int? requiredSen,
    required int outstandingSen,
    required DateTime trackedFrom,
    required List<RepaymentEvent> repayments,
    required DateTime today,
  }) {
    if (outstandingSen <= 0) return null;
    final day = DateTime(today.year, today.month, today.day);
    final from = DateTime(trackedFrom.year, trackedFrom.month, trackedFrom.day);
    final lookback = DateTime(day.year, day.month, day.day - lookbackDays);
    final floor = from.isAfter(lookback) ? from : lookback;
    // First due date strictly after the floor.
    final first = schedule.lastIndexOnOrBefore(floor) + 1;
    // Due dates up to and including the first one on or after today.
    final dates = <DateTime>[];
    for (var i = first; dates.length < 200; i++) {
      final d = schedule.at(i);
      dates.add(d);
      if (!d.isBefore(day)) break;
    }
    final required = requiredSen ?? 1;
    final remaining = [for (final _ in dates) required];
    final sorted = [...repayments]..sort((a, b) => a.at.compareTo(b.at));
    for (final r in sorted) {
      final paidOn = DateTime(r.at.year, r.at.month, r.at.day);
      var amount = r.amountSen;
      for (var i = 0; i < dates.length && amount > 0; i++) {
        if (remaining[i] == 0) continue;
        final periodStart = schedule.at(first + i - 1);
        if (!periodStart.isBefore(paidOn)) break;
        final take = amount < remaining[i] ? amount : remaining[i];
        remaining[i] -= take;
        amount -= take;
      }
    }
    DateTime? overdueSince;
    var overdueCount = 0;
    var overdueSen = 0;
    for (var i = 0; i < dates.length; i++) {
      if (!dates[i].isBefore(day) || remaining[i] == 0) continue;
      overdueSince ??= dates[i];
      overdueCount++;
      overdueSen += remaining[i];
    }
    if (overdueSen > outstandingSen) overdueSen = outstandingSen;
    var next = dates.last;
    var nextRemaining = remaining.last;
    if (next.isBefore(day) || nextRemaining == 0) {
      // Paid already (or only past dates were checked): the following due date is next.
      next = schedule.at(schedule.lastIndexOnOrBefore(next.isBefore(day) ? day : next) + 1);
      if (next.isBefore(day)) next = day;
      nextRemaining = required;
    }
    final nextAmount = requiredSen == null
        ? null
        : (nextRemaining > outstandingSen ? outstandingSen : nextRemaining);
    return DueState(
      nextDue: next,
      nextAmountSen: nextAmount,
      today: day,
      overdueSince: overdueSince,
      overdueCount: overdueCount,
      overdueSen: requiredSen == null ? 0 : overdueSen,
    );
  }
}
