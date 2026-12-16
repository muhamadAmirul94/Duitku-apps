import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late TransactionRepository repo;
  late Category salary;
  late Category food;
  late Category transport;

  setUp(() async {
    db = await openTestDatabase();
    repo = TransactionRepository(db);
    final income = await repo.categories(TransactionType.income);
    final expense = await repo.categories(TransactionType.expense);
    salary = income.firstWhere((c) => c.systemKey == 'salary');
    food = expense.firstWhere((c) => c.systemKey == 'food');
    transport = expense.firstWhere((c) => c.systemKey == 'transport');
  });
  tearDown(() => db.close());

  TransactionDraft draft(Category c, int sen, DateTime at, {String? note}) => TransactionDraft(
    type: c.type,
    amountSen: sen,
    categoryId: c.id,
    walletId: kCashWalletId,
    occurredAt: at,
    note: note,
  );

  test('insert, read back, update and delete', () async {
    final id = await repo.insert(draft(food, 1250, DateTime(2026, 12, 10, 13), note: '  Nasi lemak  '));
    var tx = await repo.byId(id);
    expect(tx!.amountSen, 1250);
    expect(tx.type, TransactionType.expense);
    expect(tx.category.systemKey, 'food');
    expect(tx.note, 'Nasi lemak');
    expect(tx.signedSen, -1250);

    await repo.update(id, draft(transport, 800, DateTime(2026, 12, 11), note: ''));
    tx = await repo.byId(id);
    expect(tx!.amountSen, 800);
    expect(tx.category.systemKey, 'transport');
    expect(tx.note, isNull);

    await repo.delete(id);
    expect(await repo.byId(id), isNull);
  });

  test('rejects invalid amounts and mismatched categories', () async {
    final at = DateTime(2026, 12, 1);
    expect(() => repo.insert(draft(food, 0, at)), throwsArgumentError);
    expect(() => repo.insert(draft(food, -5, at)), throwsArgumentError);
    expect(
      () => repo.insert(
        TransactionDraft(
          type: TransactionType.income,
          amountSen: 100,
          categoryId: food.id,
          walletId: kCashWalletId,
          occurredAt: at,
        ),
      ),
      throwsArgumentError,
    );
    expect(() => repo.update(999, draft(food, 100, at)), throwsStateError);
  });

  test('balance and month totals are exact integer sums', () async {
    await repo.insert(draft(salary, 350000, DateTime(2026, 12, 1)));
    // Ten expenses of RM 0.10 must total exactly RM 1.00.
    for (var i = 0; i < 10; i++) {
      await repo.insert(draft(food, 10, DateTime(2026, 12, 2)));
    }
    await repo.insert(draft(transport, 4520, DateTime(2026, 11, 30, 23, 59)));

    expect(await WalletRepository(db).totalBalance(), 350000 - 100 - 4520);

    final dec = await repo.monthTotals((year: 2026, month: 12));
    expect(dec.incomeSen, 350000);
    expect(dec.expenseSen, 100);
    expect(dec.netSen, 349900);

    final nov = await repo.monthTotals((year: 2026, month: 11));
    expect(nov.expenseSen, 4520);
    expect(nov.incomeSen, 0);
  });

  test('inMonth respects month boundaries and orders newest first', () async {
    await repo.insert(draft(food, 100, DateTime(2026, 11, 30, 23, 59, 59)));
    await repo.insert(draft(food, 200, DateTime(2026, 12, 1)));
    await repo.insert(draft(food, 300, DateTime(2026, 12, 31, 23, 59)));
    await repo.insert(draft(food, 400, DateTime(2027, 1, 1)));

    final dec = await repo.inMonth((year: 2026, month: 12));
    expect(dec.map((t) => t.amountSen), [300, 200]);
  });

  test('dailyExpenses buckets the last 7 days and fills gaps with zero', () async {
    final today = DateTime(2026, 12, 15, 18);
    await repo.insert(draft(food, 1000, DateTime(2026, 12, 15, 9)));
    await repo.insert(draft(food, 500, DateTime(2026, 12, 15, 20)));
    await repo.insert(draft(transport, 700, DateTime(2026, 12, 9, 8)));
    await repo.insert(draft(food, 9999, DateTime(2026, 12, 8, 23))); // outside window
    await repo.insert(draft(salary, 50000, DateTime(2026, 12, 14))); // income ignored

    final days = await repo.dailyExpenses(today: today);
    expect(days, hasLength(7));
    expect(days.first.day, DateTime(2026, 12, 9));
    expect(days.last.day, DateTime(2026, 12, 15));
    expect(days.map((d) => d.expenseSen), [700, 0, 0, 0, 0, 0, 1500]);
  });

  test('categoryTotals groups and sorts by total', () async {
    await repo.insert(draft(food, 1000, DateTime(2026, 12, 3)));
    await repo.insert(draft(food, 1500, DateTime(2026, 12, 4)));
    await repo.insert(draft(transport, 3000, DateTime(2026, 12, 4)));
    await repo.insert(draft(salary, 99999, DateTime(2026, 12, 4)));

    final totals = await repo.categoryTotals((year: 2026, month: 12), TransactionType.expense);
    expect(totals.map((t) => (t.category.systemKey, t.totalSen)), [('transport', 3000), ('food', 2500)]);
  });

  test('recent returns the latest entries with a limit', () async {
    for (var day = 1; day <= 8; day++) {
      await repo.insert(draft(food, day * 100, DateTime(2026, 12, day)));
    }
    final recent = await repo.recent(limit: 5);
    expect(recent.map((t) => t.amountSen), [800, 700, 600, 500, 400]);
  });
}
