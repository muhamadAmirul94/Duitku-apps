import 'package:mybudgetly/features/budgets/data/budget_repository.dart';
import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:mybudgetly/features/budgets/presentation/widgets/budget_summary_card.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late BudgetRepository budgets;
  late TransactionRepository transactions;
  late Category food;
  late Category transport;
  late Category salary;
  const dec = (year: 2026, month: 12);
  const nov = (year: 2026, month: 11);

  setUp(() async {
    db = await openTestDatabase();
    budgets = BudgetRepository(db);
    transactions = TransactionRepository(db);
    final expense = await transactions.categories(TransactionType.expense);
    food = expense.firstWhere((c) => c.systemKey == 'food');
    transport = expense.firstWhere((c) => c.systemKey == 'transport');
    salary = (await transactions.categories(TransactionType.income)).first;
  });
  tearDown(() => db.close());

  Future<void> spend(Category c, int sen, DateTime at) => transactions.insert(
    TransactionDraft(type: c.type, amountSen: sen, categoryId: c.id, walletId: kCashWalletId, occurredAt: at),
  );

  test('create, read, update and delete', () async {
    final id = await budgets.create(
      BudgetDraft(categoryId: food.id, amountSen: 50000, rollover: false),
      startMonth: dec,
    );
    var b = (await budgets.byId(id))!;
    expect(b.category!.systemKey, 'food');
    expect(b.amountSen, 50000);
    expect(b.startMonth, dec);

    await budgets.update(id, amountSen: 60000, rollover: true);
    b = (await budgets.byId(id))!;
    expect(b.amountSen, 60000);
    expect(b.rollover, isTrue);

    await budgets.delete(id);
    expect(await budgets.byId(id), isNull);
  });

  test('rejects duplicates, income categories and invalid amounts', () async {
    await budgets.create(
      const BudgetDraft(categoryId: null, amountSen: 100, rollover: false),
      startMonth: dec,
    );
    expect(
      () => budgets.create(
        const BudgetDraft(categoryId: null, amountSen: 200, rollover: false),
        startMonth: dec,
      ),
      throwsA(isA<BudgetExistsException>()),
    );
    expect(
      () => budgets.create(
        BudgetDraft(categoryId: salary.id, amountSen: 100, rollover: false),
        startMonth: dec,
      ),
      throwsArgumentError,
    );
    expect(
      () => budgets.create(BudgetDraft(categoryId: food.id, amountSen: 0, rollover: false), startMonth: dec),
      throwsArgumentError,
    );
  });

  test('statuses count only expenses in the month and in the category', () async {
    await budgets.create(
      const BudgetDraft(categoryId: null, amountSen: 100000, rollover: false),
      startMonth: dec,
    );
    await budgets.create(
      BudgetDraft(categoryId: food.id, amountSen: 30000, rollover: false),
      startMonth: dec,
    );

    await spend(food, 12000, DateTime(2026, 12, 1));
    await spend(food, 13000, DateTime(2026, 12, 31, 23, 59));
    await spend(transport, 5000, DateTime(2026, 12, 15));
    await spend(food, 99999, DateTime(2026, 11, 30, 23, 59)); // previous month
    await spend(food, 99999, DateTime(2027, 1, 1)); // next month
    await spend(salary, 500000, DateTime(2026, 12, 1)); // income

    final statuses = await budgets.statuses(dec);
    expect(statuses, hasLength(2));
    final overall = statuses.first;
    expect(overall.budget.isOverall, isTrue);
    expect(overall.spentSen, 30000);
    expect(overall.level, BudgetLevel.onTrack);

    final foodStatus = statuses.last;
    expect(foodStatus.spentSen, 25000);
    expect(foodStatus.remainingSen, 5000);
    expect(foodStatus.level, BudgetLevel.warning);
  });

  test('budgets do not apply before their start month', () async {
    await budgets.create(
      const BudgetDraft(categoryId: null, amountSen: 100000, rollover: false),
      startMonth: dec,
    );
    expect(await budgets.statuses(nov), isEmpty);
  });

  test('rollover uses real spending from earlier months', () async {
    await budgets.create(BudgetDraft(categoryId: food.id, amountSen: 50000, rollover: true), startMonth: nov);
    await spend(food, 20000, DateTime(2026, 11, 10)); // RM 300 unspent in Nov
    await spend(food, 10000, DateTime(2026, 12, 2));

    final s = (await budgets.statuses(dec)).single;
    expect(s.carrySen, 30000);
    expect(s.limitSen, 80000);
    expect(s.remainingSen, 70000);
  });

  test('budgetAlertFor prefers the worst level, then the category budget', () async {
    await budgets.create(
      const BudgetDraft(categoryId: null, amountSen: 10000, rollover: false),
      startMonth: dec,
    );
    await budgets.create(BudgetDraft(categoryId: food.id, amountSen: 5000, rollover: false), startMonth: dec);
    await budgets.create(
      BudgetDraft(categoryId: transport.id, amountSen: 100, rollover: false),
      startMonth: dec,
    );

    await spend(food, 4500, DateTime(2026, 12, 3)); // food 90%: warning; overall 45%
    var alert = budgetAlertFor(await budgets.statuses(dec), food.id);
    expect(alert!.budget.category!.id, food.id);
    expect(alert.level, BudgetLevel.warning);

    await spend(transport, 5000, DateTime(2026, 12, 3)); // overall 95%, transport over
    alert = budgetAlertFor(await budgets.statuses(dec), food.id);
    expect(alert!.level, BudgetLevel.warning); // food warning beats overall warning
    expect(alert.budget.isOverall, isFalse);

    await spend(food, 1000, DateTime(2026, 12, 4)); // food 110%: over, overall 105%: over
    alert = budgetAlertFor(await budgets.statuses(dec), food.id);
    expect(alert!.level, BudgetLevel.over);
    expect(alert.budget.category!.id, food.id);

    expect(budgetAlertFor(await budgets.statuses(dec), salary.id)!.budget.isOverall, isTrue);
  });
}
