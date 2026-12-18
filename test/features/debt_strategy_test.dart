import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/debts/domain/advice.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/debts/domain/payoff.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';

const _category = Category(
  id: 15,
  type: TransactionType.expense,
  systemKey: 'debt_out',
  customName: null,
  iconKey: 'debt',
  color: Color(0xFF000000),
);
const _wallet = Wallet(
  id: 1,
  kind: WalletKind.cash,
  systemKey: 'cash',
  customName: null,
  color: Color(0xFF000000),
  openingBalanceSen: 0,
);

final today = DateTime(2027, 3, 10);

DebtStatus debt(
  int id, {
  required int owed,
  int payment = 10000,
  int rateBp = 0,
  DebtPlan plan = DebtPlan.reducing,
  bool extraAllowed = true,
  int? priority,
  DueState? due,
  bool archived = false,
}) => DebtStatus(
  debt: Debt(
    id: id,
    direction: DebtDirection.borrowed,
    kind: DebtKind.personal,
    name: 'Debt $id',
    plan: plan,
    balanceSen: owed,
    originalSen: owed,
    balanceAt: DateTime(2027),
    rateBp: rateBp,
    principalSen: null,
    termMonths: null,
    paymentSen: payment,
    dueDay: 15,
    category: _category,
    wallet: _wallet,
    cardWallet: null,
    creditLimitSen: null,
    extraAllowed: extraAllowed,
    priority: priority,
    isArchived: archived,
  ),
  outstandingSen: owed,
  paidThisMonth: false,
  due: due,
);

DueState dueOn(DateTime next, {int? amount = 10000, DateTime? overdueSince, int overdueSen = 0}) => DueState(
  nextDue: next,
  nextAmountSen: amount,
  today: today,
  overdueSince: overdueSince,
  overdueCount: overdueSince == null ? 0 : 1,
  overdueSen: overdueSen,
);

void main() {
  group('strategy order', () {
    final small = PlanDebt.fromStatus(debt(1, owed: 50000, rateBp: 300))!;
    final big = PlanDebt.fromStatus(debt(2, owed: 900000, rateBp: 1800))!;
    final middle = PlanDebt.fromStatus(debt(3, owed: 300000, rateBp: 900, priority: 0))!;

    test('snowball: smallest balance first', () {
      expect(PayoffPlanner.order([big, middle, small], PayoffStrategy.snowball).map((d) => d.id), [1, 3, 2]);
    });

    test('avalanche: highest rate first', () {
      expect(PayoffPlanner.order([small, middle, big], PayoffStrategy.avalanche).map((d) => d.id), [2, 3, 1]);
    });

    test('manual: the user order first, unranked debts after by balance', () {
      expect(PayoffPlanner.order([big, small, middle], PayoffStrategy.manual).map((d) => d.id), [3, 1, 2]);
    });

    test('flat-rate loans rank by their rate but add no interest in the simulation', () {
      final flat = PlanDebt.fromStatus(debt(4, owed: 100000, rateBp: 500, plan: DebtPlan.instalment))!;
      expect(flat.rateBp, 0);
      expect(flat.sortRateBp, 500);
      expect(PayoffPlanner.order([small, flat], PayoffStrategy.avalanche).first.id, 4);
    });

    test('archived and settled debts are not planned', () {
      expect(PlanDebt.fromStatus(debt(5, owed: 1000, archived: true)), isNull);
      expect(PlanDebt.fromStatus(debt(6, owed: 0)), isNull);
    });
  });

  group('simulation', () {
    test('minimums are always paid and extra goes to the target; it rolls over after settlement', () {
      const a = PlanDebt(id: 1, balanceSen: 30000, paymentSen: 10000);
      const b = PlanDebt(id: 2, balanceSen: 100000, paymentSen: 10000);
      final plan = PayoffPlanner.simulate([a, b], strategy: PayoffStrategy.snowball, extraSen: 10000);
      // Month 0: a gets 10,000 + 10,000 extra, b its 10,000. Month 1: a settles with 10,000 and the
      // other 10,000 (of a's budget) rolls to b.
      expect(plan.payoffIndex[1], 1);
      expect(plan.balances[0], 10000 + 90000);
      expect(plan.balances[1], 0 + 70000);
      // After a is settled its 10,000 minimum and the 10,000 extra roll into b: 30,000 a month.
      expect(plan.balances[2], 40000);
      expect(plan.payoffIndex[2], 4);
      expect(plan.totalPaidSen, 130000);
    });

    test('a debt excluded from extra payments gets only its minimum', () {
      const penalty = PlanDebt(id: 1, balanceSen: 30000, paymentSen: 10000, extraAllowed: false);
      const other = PlanDebt(id: 2, balanceSen: 100000, paymentSen: 10000);
      final plan = PayoffPlanner.simulate(
        [penalty, other],
        strategy: PayoffStrategy.snowball,
        extraSen: 10000,
      );
      // The penalty loan is smallest but still takes three months; extra went to the other debt.
      expect(plan.payoffIndex[1], 2);
      expect(plan.balances[0], 20000 + 80000);
    });

    test('avalanche pays less interest than snowball, and both less than minimums only', () {
      const card = PlanDebt(id: 1, balanceSen: 500000, paymentSen: 15000, rateBp: 1800);
      const family = PlanDebt(id: 2, balanceSen: 80000, paymentSen: 10000);
      final c = PlanComparison.of([card, family], 20000);
      expect(c.avalanche.totalInterestSen, lessThanOrEqualTo(c.snowball.totalInterestSen));
      expect(c.interestSaved(PayoffStrategy.avalanche), greaterThan(0));
      expect(c.snowballExtraInterest(), c.snowball.totalInterestSen - c.avalanche.totalInterestSen);
      expect(c.minimumOnly.months, greaterThan(c.avalanche.months));
    });

    test('milestones from the month-by-month balance', () {
      const d = PlanDebt(id: 1, balanceSen: 100000, paymentSen: 25000);
      final plan = PayoffPlanner.simulate([d]);
      expect(plan.milestone(100000, 25), 0);
      expect(plan.milestone(100000, 50), 1);
      expect(plan.milestone(100000, 100), 3);
    });

    test('interest is integer sen in every currency', () {
      addTearDown(() => Money.currency = Currency.myr);
      Money.currency = Currency.fromCode('JPY');
      const d = PlanDebt(id: 1, balanceSen: 12345600, paymentSen: 1000000, rateBp: 1499);
      final plan = PayoffPlanner.simulate([d]);
      expect(plan.finished, isTrue);
      expect(plan.totalPaidSen, 12345600 + plan.totalInterestSen);
    });
  });

  group('recommendations', () {
    RepaymentAdvice advise(
      List<DebtStatus> debts, {
      int extra = 20000,
      int available = 1000000,
      int essentials = 0,
      PayoffStrategy strategy = PayoffStrategy.snowball,
    }) => RepaymentAdvisor.advise(
      debts: debts,
      strategy: strategy,
      extraSen: extra,
      availableSen: available,
      essentialsSen: essentials,
      today: today,
    );

    test('lists overdue payments first, then those due soon, and extra to the target', () {
      final a = debt(1, owed: 50000, due: dueOn(DateTime(2027, 3, 20)));
      final b = debt(
        2,
        owed: 300000,
        due: dueOn(DateTime(2027, 3, 15), overdueSince: DateTime(2027, 2, 15), overdueSen: 10000),
      );
      final advice = advise([a, b]);
      expect(advice.required.map((p) => (p.status.debt.id, p.overdue)), [(2, true), (2, false), (1, false)]);
      expect(advice.requiredSen, 30000);
      expect(advice.hasOverdue, isTrue);
      expect(advice.shortfallSen, 0);
      expect(advice.extra!.status.debt.id, 1);
      expect(advice.extra!.amountSen, 20000);
    });

    test('never suggests extra when funds do not cover minimums and bills', () {
      final a = debt(1, owed: 50000, due: dueOn(DateTime(2027, 3, 20)));
      final b = debt(2, owed: 300000, due: dueOn(DateTime(2027, 3, 25), amount: 40000));
      final advice = advise([a, b], available: 45000, essentials: 20000);
      expect(advice.requiredSen, 50000);
      expect(advice.shortfallSen, 25000);
      expect(advice.extra, isNull);
      expect(advice.noExtraReason, NoExtraReason.shortOfFunds);
      // The required payments are still all listed: none is skipped for another debt.
      expect(advice.required, hasLength(2));
    });

    test('extra is limited by what is left after required payments and by what is owed', () {
      final a = debt(1, owed: 25000, due: dueOn(DateTime(2027, 3, 20)));
      expect(advise([a], available: 1000000).extra!.amountSen, 15000);
      expect(advise([a], available: 18000).extra!.amountSen, 8000);
      expect(advise([a], available: 10000).noExtraReason, NoExtraReason.noRoom);
    });

    test('excluded debts are never the target', () {
      final penalty = debt(1, owed: 20000, extraAllowed: false, due: dueOn(DateTime(2027, 3, 20)));
      final other = debt(2, owed: 900000, due: dueOn(DateTime(2027, 3, 21)));
      expect(advise([penalty, other]).extra!.status.debt.id, 2);
      expect(advise([penalty]).noExtraReason, NoExtraReason.allExcluded);
    });

    test('no extra budget: required payments only', () {
      final a = debt(1, owed: 50000, due: dueOn(DateTime(2027, 3, 20)));
      final advice = advise([a], extra: 0);
      expect(advice.extra, isNull);
      expect(advice.noExtraReason, NoExtraReason.noBudget);
      expect(advice.target!.debt.id, 1);
    });

    test('payments due after the horizon and settled or archived debts are left out', () {
      final later = debt(1, owed: 50000, due: dueOn(DateTime(2027, 5, 1)));
      final archived = debt(2, owed: 50000, archived: true, due: dueOn(DateTime(2027, 3, 12)));
      final settled = debt(3, owed: 0, due: dueOn(DateTime(2027, 3, 12)));
      final advice = advise([later, archived, settled]);
      expect(advice.required, isEmpty);
      expect(advice.target!.debt.id, 1);
    });

    test('the target follows the strategy', () {
      final small = debt(1, owed: 50000, rateBp: 300, due: dueOn(DateTime(2027, 3, 20)));
      final costly = debt(2, owed: 900000, rateBp: 1800, due: dueOn(DateTime(2027, 3, 20)));
      expect(advise([small, costly]).target!.debt.id, 1);
      expect(advise([small, costly], strategy: PayoffStrategy.avalanche).target!.debt.id, 2);
    });
  });
}
