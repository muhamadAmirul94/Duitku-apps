import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/core/utils/budget_cycle.dart';
import 'package:mybudgetly/features/bills/data/bill_repository.dart';
import 'package:mybudgetly/features/bills/domain/bill.dart';
import 'package:mybudgetly/features/bills/domain/recurrence.dart';
import 'package:mybudgetly/features/budgets/data/budget_repository.dart';
import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/forecast/data/forecast_repository.dart';
import 'package:mybudgetly/features/forecast/domain/forecast.dart';
import 'package:mybudgetly/features/forecast/domain/health.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  final now = DateTime(2026, 12, 16, 10);

  group('health engine', () {
    const history = [MonthFlow(incomeSen: 100000, expenseSen: 85000)];

    test('scores every part with integer maths and explains the parts', () {
      final h = HealthEngine.compute(
        history: history,
        spendableSen: 255000,
        hasDebts: true,
        monthlyDebtPaymentsSen: 20000,
        budgetsChecked: 6,
        budgetsKept: 5,
      );
      final savings = h.part(HealthPart.savingsRate);
      expect(savings.value, 1500); // 15.00% in basis points
      expect(savings.points, 18); // 1500 * 25 ~/ 2000
      final debt = h.part(HealthPart.debtLoad);
      expect(debt.value, 2000);
      expect(debt.points, 18); // (5000 - 2000) * 25 ~/ 4000
      final fund = h.part(HealthPart.emergencyFund);
      expect(fund.value, 300); // 3.00 months
      expect(fund.points, 12);
      final budgets = h.part(HealthPart.budgets);
      expect(budgets.value, 83);
      expect(budgets.points, 20);
      expect(h.total, 68);
      expect(h.band, HealthBand.steady);
      expect(h.months, 1);
    });

    test('limits, missing parts and too little history', () {
      // Spending more than income scores nothing; no debts scores in full; 6+ months is full.
      final h = HealthEngine.compute(
        history: const [
          MonthFlow(incomeSen: 100000, expenseSen: 130000),
          MonthFlow(incomeSen: 100000, expenseSen: 110000),
        ],
        spendableSen: 10000000,
        hasDebts: false,
        monthlyDebtPaymentsSen: 0,
        budgetsChecked: 0,
        budgetsKept: 0,
      );
      expect(h.part(HealthPart.savingsRate).value, -2000);
      expect(h.part(HealthPart.savingsRate).points, 0);
      expect(h.part(HealthPart.debtLoad).points, 25);
      expect(h.part(HealthPart.emergencyFund).points, 25);
      expect(h.part(HealthPart.budgets).isAvailable, isFalse);
      // Scaled to the three parts measured: 50 of 75.
      expect(h.total, 67);
      expect(h.band, HealthBand.steady);

      // Debt payments of half the income or more score nothing.
      expect(HealthEngine.debtLoad(incomeSen: 100000, hasDebts: true, paymentsSen: 60000).points, 0);
      expect(HealthEngine.debtLoad(incomeSen: 100000, hasDebts: true, paymentsSen: 10000).points, 25);
      // Debts but no income: not measured rather than guessed.
      expect(HealthEngine.debtLoad(incomeSen: 0, hasDebts: true, paymentsSen: 10000).isAvailable, isFalse);
      // A negative balance counts as no emergency fund.
      expect(HealthEngine.emergencyFund(spendableSen: -5000, monthlyExpenseSen: 1000).points, 0);

      final empty = HealthEngine.compute(
        history: const [],
        spendableSen: 100000,
        hasDebts: false,
        monthlyDebtPaymentsSen: 0,
        budgetsChecked: 0,
        budgetsKept: 0,
      );
      expect(empty.total, isNull);
      expect(empty.band, isNull);

      // One measurable part is not enough for a score.
      final onePart = HealthEngine.compute(
        history: const [MonthFlow(incomeSen: 0, expenseSen: 0)],
        spendableSen: 0,
        hasDebts: true,
        monthlyDebtPaymentsSen: 5000,
        budgetsChecked: 2,
        budgetsKept: 2,
      );
      expect(onePart.available.length, 1);
      expect(onePart.total, isNull);
    });

    test('the total rounds to the nearest point', () {
      const h = HealthScore(
        months: 1,
        components: [
          HealthComponent(part: HealthPart.savingsRate, points: 25, value: 2500),
          HealthComponent(part: HealthPart.debtLoad, points: 25, value: 0),
          HealthComponent(part: HealthPart.emergencyFund, points: 0, value: 0),
          HealthComponent.unavailable(HealthPart.budgets),
        ],
      );
      expect(h.total, 67); // 50 / 75 = 66.7
      expect(h.band, HealthBand.steady);
      const low = HealthScore(
        months: 1,
        components: [
          HealthComponent(part: HealthPart.savingsRate, points: 5, value: 400),
          HealthComponent(part: HealthPart.debtLoad, points: 10, value: 3400),
          HealthComponent(part: HealthPart.emergencyFund, points: 5, value: 120),
          HealthComponent(part: HealthPart.budgets, points: 15, value: 60),
        ],
      );
      expect(low.total, 35);
      expect(low.band, HealthBand.attention);
    });
  });

  group('with a database', () {
    late Database db;
    late TransactionRepository txns;
    late Category food;
    late Category salary;
    late Category utilities;
    late int cardId;

    setUp(() async {
      db = await openTestDatabase();
      await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
      await db.insert('settings', {'key': 'language', 'value': 'en'});
      await db.insert('profile', {
        'id': 1,
        'name': 'Aisyah',
        'avatar_color': 0xFF10B981,
        'created_at': 0,
        'updated_at': 0,
      });
      txns = TransactionRepository(db);
      final expense = await txns.categories(TransactionType.expense);
      food = expense.firstWhere((c) => c.systemKey == 'food');
      utilities = expense.firstWhere((c) => c.systemKey == 'bills');
      salary = (await txns.categories(TransactionType.income)).first;
      cardId = await WalletRepository(db).create(
        const WalletDraft(
          kind: WalletKind.creditCard,
          name: 'Visa',
          colorValue: 0xFF3B82F6,
          openingBalanceSen: 0,
        ),
      );
    });
    tearDown(() => db.close());

    Future<int> record(TransactionType type, Category c, int sen, DateTime at, {int? wallet, int? billId}) =>
        txns.insert(
          TransactionDraft(
            type: type,
            amountSen: sen,
            categoryId: c.id,
            walletId: wallet ?? kCashWalletId,
            occurredAt: at,
          ),
          billId: billId,
        );

    Future<int> bill(String name, int sen, DateTime nextDue, {bool income = false, bool active = true}) =>
        BillRepository(db).create(
          BillDraft(
            type: income ? TransactionType.income : TransactionType.expense,
            name: name,
            amountSen: sen,
            categoryId: income ? salary.id : utilities.id,
            walletId: kCashWalletId,
            frequency: Frequency.monthly,
            interval: 1,
            nextDue: nextDue,
            remindDaysBefore: null,
            isActive: active,
          ),
        );

    /// Cash RM850 today; everyday income RM20 and spending RM10 a day over 90 days; rent, a
    /// salary, an overdue phone bill and a loan with RM300 left at RM200 a month.
    Future<void> seedScenario() async {
      await record(TransactionType.income, salary, 180000, DateTime(2026, 9, 17, 12));
      for (final m in [10, 11, 12]) {
        await record(TransactionType.expense, food, 30000, DateTime(2026, m, 5));
      }
      // Card spending and bill payments are not everyday cash spending.
      await record(TransactionType.expense, food, 50000, DateTime(2026, 11, 20), wallet: cardId);
      final phone = await bill('Phone', 5000, DateTime(2026, 12, 10));
      await record(TransactionType.expense, utilities, 5000, DateTime(2026, 11, 10), billId: phone);
      await bill('Rent', 120000, DateTime(2027, 1, 1));
      await bill('Salary', 100000, DateTime(2027, 1, 25), income: true);
      await bill('Old gym', 9900, DateTime(2027, 1, 3), active: false);
      final exp = await txns.categories(TransactionType.expense);
      final loan = await DebtRepository(db).create(
        DebtDraft(
          direction: DebtDirection.borrowed,
          kind: DebtKind.personal,
          name: 'Loan',
          plan: DebtPlan.flexible,
          categoryId: exp.firstWhere((c) => c.systemKey == 'debt_out').id,
          walletId: kCashWalletId,
          balanceSen: 30000,
          paymentSen: 20000,
          dueDay: 20,
        ),
      );
      // Tracked from 1 December, so no payment is missed yet.
      await db.update(
        'debts',
        {'balance_at': DateTime(2026, 12, 1).millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [loan],
      );
    }

    Future<Forecast> forecast() async {
      final repo = ForecastRepository(db);
      return ForecastEngine.compute(
        now: now,
        startSen: await repo.spendableSen(),
        bills: await BillRepository(db).all(),
        debts: await DebtRepository(db).statuses(now),
        baseline: await repo.baseline(now),
      );
    }

    test('forecast adds scheduled amounts and spreads everyday money over the days', () async {
      await seedScenario();
      final f = await forecast();
      expect(f.startSen, 85000); // the card's RM500 is not spendable money
      expect(f.baseline.days, 90);
      expect(f.baseline.incomeSen, 180000);
      expect(f.baseline.spendSen, 90000);
      expect(f.baseline.spendOver(1), 1000);

      expect(f.balanceAt(0), 80000); // the overdue phone bill counts today
      expect(f.balanceAt(4), 64000); // loan RM200 on 20 Dec, plus 4 days of +RM10
      expect(f.balanceAt(15), 75000);
      expect(f.balanceAt(16), -44000); // rent on 1 Jan
      expect(f.firstBelowZero(30), 16);
      expect(f.lowest(30), (day: 16, sen: -44000));
      expect(f.balanceAt(30), -35000);
      expect(f.balanceAt(90), -35000);

      // The loan stops at what is owed: RM200 then RM100.
      final loan = f.flows.where((x) => x.source == FlowSource.debt).toList();
      expect(loan.map((x) => (x.date, x.amountSen)), [
        (DateTime(2026, 12, 20), 20000),
        (DateTime(2027, 1, 20), 10000),
      ]);
      // The paused bill is left out; the overdue one is placed on today.
      expect(f.flows.where((x) => x.name == 'Old gym'), isEmpty);
      final phone = f.flows.firstWhere((x) => x.name == 'Phone');
      expect(phone.overdue, isTrue);
      expect(phone.date, DateTime(2026, 12, 16));
      expect(f.scheduledInSen(90), 200000);
      expect(f.scheduledOutSen(90), 410000);
      expect(f.scheduledOutSen(30), 5000 + 20000 + 120000 + 5000);
    });

    test('a debt reminded by a bill is counted once, through the bill', () async {
      await seedScenario();
      final loanId = (await db.query('debts')).single['id'] as int;
      final reminderId = await DebtRepository(db).createReminder(loanId, now: now);
      final status = (await DebtRepository(db).statuses(now)).single;
      expect(status.reminderBillId, reminderId);
      final today = DateTime(2026, 12, 16);
      final end = DateTime(2027, 3, 16);
      expect(ForecastEngine.debtFlows(status, today: today, end: end), isEmpty);
      final f = await forecast();
      final fromReminder = f.flows.where((x) => x.id == reminderId && x.source == FlowSource.debt).toList();
      expect(fromReminder, isNotEmpty);
      expect(fromReminder.map((x) => x.date).toSet().length, fromReminder.length);
    });

    test('little history leaves everyday spending out', () async {
      await record(TransactionType.expense, food, 5000, DateTime(2026, 12, 10));
      final f = await forecast();
      expect(f.baseline.isAvailable, isFalse);
      expect(f.balanceAt(90), -5000);
    });

    test('health months skip a half-recorded first month and use the budget cycle', () async {
      final repo = ForecastRepository(db);
      // Records start on 20 September: September is not complete enough to count.
      await record(TransactionType.income, salary, 100000, DateTime(2026, 9, 20));
      for (final m in [10, 11]) {
        await record(TransactionType.income, salary, 100000, DateTime(2026, m, 1));
        await record(TransactionType.expense, food, 70000, DateTime(2026, m, 12));
      }
      // December's spending is the current month, not part of the score.
      await record(TransactionType.expense, food, 99000, DateTime(2026, 12, 2));
      const cycle = BudgetCycle.calendar;
      final months = await repo.healthMonths(now, cycle);
      expect(months, [(year: 2026, month: 11), (year: 2026, month: 10)]);
      final flows = await repo.monthFlows(months, cycle);
      expect(flows.map((m) => (m.incomeSen, m.expenseSen)), [(100000, 70000), (100000, 70000)]);

      await BudgetRepository(db).create(
        BudgetDraft(categoryId: food.id, amountSen: 75000, rollover: false),
        startMonth: (year: 2026, month: 10),
      );
      await record(TransactionType.expense, food, 10000, DateTime(2026, 11, 28));
      final budgets = await repo.budgetRecord(months, cycle);
      expect(budgets, (checked: 2, kept: 1)); // November went over
    });

    testWidgets('Home shows the outlook; the forecast warns before the balance goes below zero', (
      tester,
    ) async {
      await seedScenario();
      await pumpApp(tester, db, now: now);
      await passSplash(tester);
      await scrollTo(tester, find.byKey(const Key('outlookCard')));
      expect(find.text('Expected in 30 days'), findsOneWidget);
      expect(find.text(Money.format(-35000)), findsOneWidget);
      expect(find.textContaining('may go below zero around Jan 1'), findsOneWidget);

      await tester.tap(find.byKey(const Key('outlookForecast')));
      await tester.pumpAndSettle();
      expect(find.text('Cash-flow forecast'), findsOneWidget);
      expect(find.byKey(const Key('forecastWarning')), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('Overdue, counted today'), findsOneWidget);

      await tester.tap(find.byKey(const Key('forecastDays_90')));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const Key('forecastEnd'))).data, Money.format(-35000));
      expect(
        tester.widget<Text>(find.byKey(const Key('forecastTotals'))).data,
        'In ${Money.format(200000)} · Out ${Money.format(410000)}',
      );
      // Looking at the forecast changes nothing.
      expect(await db.query('transactions'), hasLength(6));
    });

    testWidgets('the health score explains each part', (tester) async {
      for (final m in [9, 10, 11]) {
        await record(TransactionType.income, salary, 500000, DateTime(2026, m, 1));
        await record(TransactionType.expense, food, 400000, DateTime(2026, m, 10));
      }
      // This month's spending is not part of the score, but lowers today's balance to RM2,000.
      await record(TransactionType.expense, food, 100000, DateTime(2026, 12, 3));
      await bill('Rent', 120000, DateTime(2027, 1, 1));
      await pumpApp(tester, db, now: now);
      await passSplash(tester);
      await scrollTo(tester, find.byKey(const Key('outlookHealth')));
      // Savings 20% = 25, no debts = 25, emergency 2000 / 4000 = 0.5 month = 2, no budgets: 52 / 75.
      expect(find.text('69 / 100 · Steady'), findsOneWidget);
      await tester.tap(find.byKey(const Key('outlookHealth')));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const Key('healthTotal'))).data, '69');
      expect(find.text('20.0% of income kept'), findsOneWidget);
      expect(find.text('No debt payments to make'), findsOneWidget);
      expect(find.text('0.5 months of spending'), findsOneWidget);
      await scrollTo(tester, find.byKey(const Key('healthPart_budgets')));
      expect(find.text('No budgets in these months. Set one to include this part.'), findsOneWidget);
    });
  });
}
