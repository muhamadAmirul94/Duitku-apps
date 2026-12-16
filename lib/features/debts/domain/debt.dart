import 'package:material_ui/material_ui.dart';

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
  other('other');

  const DebtKind(this.dbValue);

  final String dbValue;

  /// Kinds offered for money owed to the user.
  static const lentKinds = [person, other];

  /// The repayment plan suggested for a new debt of this kind.
  DebtPlan get defaultPlan => switch (this) {
    ptptn || car || personal || bnpl => DebtPlan.instalment,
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
  });

  static const int maxNameLength = 40;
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

  bool get isLent => direction == DebtDirection.lent;

  bool get followsCard => cardWallet != null;

  /// Whether interest accrues on the balance each month.
  bool get accruesInterest => plan == DebtPlan.reducing && rateBp > 0;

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
  });

  final Debt debt;

  /// Never negative.
  final int outstandingSen;

  /// Whether this month's payment is done: a repayment was recorded this
  /// month, or the balance was entered this month after the due day.
  final bool paidThisMonth;

  /// Active bill that reminds the user to pay, if any.
  final int? reminderBillId;

  /// Fully repaid. A card that follows a wallet is never settled: it can be
  /// used again.
  bool get isSettled => !debt.followsCard && outstandingSen == 0;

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
}

/// When creating a debt, optionally record the money changing hands now.
@immutable
class LoanRecord {
  const LoanRecord({required this.walletId, required this.occurredAt});

  final int walletId;
  final DateTime occurredAt;
}
