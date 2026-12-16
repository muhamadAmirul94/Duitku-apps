import 'package:mybudgetly/features/bills/data/bill_repository.dart';
import 'package:mybudgetly/features/bills/domain/bill.dart';
import 'package:mybudgetly/features/bills/domain/recurrence.dart';
import 'package:mybudgetly/features/budgets/data/budget_repository.dart';
import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:mybudgetly/features/categories/data/category_repository.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late BillRepository bills;
  late Category billsCategory;
  late Category salary;

  setUp(() async {
    db = await openTestDatabase();
    bills = BillRepository(db);
    final tx = TransactionRepository(db);
    billsCategory = (await tx.categories(TransactionType.expense)).firstWhere((c) => c.systemKey == 'bills');
    salary = (await tx.categories(TransactionType.income)).firstWhere((c) => c.systemKey == 'salary');
  });
  tearDown(() => db.close());

  BillDraft draft({
    String name = 'TNB',
    int sen = 15000,
    TransactionType type = TransactionType.expense,
    int? categoryId,
    int walletId = kCashWalletId,
    Frequency frequency = Frequency.monthly,
    int interval = 1,
    DateTime? due,
    int? remind = 1,
    bool active = true,
  }) => BillDraft(
    type: type,
    name: name,
    amountSen: sen,
    categoryId: categoryId ?? (type == TransactionType.income ? salary.id : billsCategory.id),
    walletId: walletId,
    frequency: frequency,
    interval: interval,
    nextDue: due ?? DateTime(2027, 1, 31),
    remindDaysBefore: remind,
    isActive: active,
  );

  test('create and read back', () async {
    final id = await bills.create(draft(name: '  Unifi  ', sen: 12900, remind: 3, interval: 2));
    final b = (await bills.byId(id))!;
    expect(b.name, 'Unifi');
    expect(b.amountSen, 12900);
    expect(b.category.systemKey, 'bills');
    expect(b.wallet.id, kCashWalletId);
    expect(b.frequency, Frequency.monthly);
    expect(b.interval, 2);
    expect(b.nextDue, DateTime(2027, 1, 31));
    expect(b.remindDaysBefore, 3);
    expect(b.isActive, isTrue);
    final row = (await db.query('bills')).single;
    expect(row['start_date'], 20270131);
    expect(row['next_index'], 0);
    expect(await bills.all(), hasLength(1));
  });

  test('validates name, amount, interval, reminder, category type and wallet', () async {
    expect(() => bills.create(draft(name: '  ')), throwsArgumentError);
    expect(() => bills.create(draft(sen: 0)), throwsArgumentError);
    expect(() => bills.create(draft(interval: 0)), throwsArgumentError);
    expect(() => bills.create(draft(interval: 13)), throwsArgumentError);
    expect(() => bills.create(draft(remind: 31)), throwsArgumentError);
    expect(() => bills.create(draft(categoryId: salary.id)), throwsArgumentError);
    expect(() => bills.create(draft(walletId: 999)), throwsArgumentError);
    expect(await db.query('bills'), isEmpty);
  });

  test('pay records a linked transaction and moves to the next due date', () async {
    final id = await bills.create(draft(sen: 15000));
    final paidAt = DateTime(2027, 1, 30, 10);
    final txId = await bills.pay(id, amountSen: 16245, walletId: kCashWalletId, paidAt: paidAt);

    final tx = (await TransactionRepository(db).byId(txId))!;
    expect(tx.type, TransactionType.expense);
    expect(tx.amountSen, 16245);
    expect(tx.category.systemKey, 'bills');
    expect(tx.note, 'TNB');
    expect(tx.occurredAt, paidAt);
    expect((await db.query('transactions')).single['bill_id'], id);

    final b = (await bills.byId(id))!;
    expect(b.nextIndex, 1);
    expect(b.nextDue, DateTime(2027, 2, 28));
    expect((await bills.payments(id)).single.id, txId);
    // The payment is an ordinary expense: wallet balance and budgets see it.
    expect(await WalletRepository(db).totalBalance(), -16245);
    await BudgetRepository(db).create(
      const BudgetDraft(categoryId: null, amountSen: 50000, rollover: false),
      startMonth: (year: 2027, month: 1),
    );
    expect((await BudgetRepository(db).statuses((year: 2027, month: 1))).single.spentSen, 16245);
  });

  test('receiving recurring income records income in the chosen wallet', () async {
    final bank = await WalletRepository(
      db,
    ).create(const WalletDraft(kind: WalletKind.bank, name: 'Maybank', colorValue: 0, openingBalanceSen: 0));
    final id = await bills.create(
      draft(name: 'Salary', type: TransactionType.income, sen: 500000, walletId: bank),
    );
    await bills.pay(id, amountSen: 500000, walletId: bank, paidAt: DateTime(2027, 1, 31, 9));
    final tx = (await TransactionRepository(db).inMonth((year: 2027, month: 1))).single;
    expect(tx.type, TransactionType.income);
    expect(tx.wallet.id, bank);
    expect((await WalletRepository(db).balances()).firstWhere((b) => b.wallet.id == bank).balanceSen, 500000);
  });

  test('a failed payment changes nothing', () async {
    final id = await bills.create(draft());
    expect(
      () => bills.pay(id, amountSen: 0, walletId: kCashWalletId, paidAt: DateTime(2027)),
      throwsArgumentError,
    );
    expect(() => bills.pay(id, amountSen: 100, walletId: 999, paidAt: DateTime(2027)), throwsArgumentError);
    expect(
      () => bills.pay(999, amountSen: 100, walletId: kCashWalletId, paidAt: DateTime(2027)),
      throwsStateError,
    );
    await pumpEventQueue();
    expect(await db.query('transactions'), isEmpty);
    expect((await bills.byId(id))!.nextIndex, 0);
  });

  test('skip moves on without a transaction', () async {
    final id = await bills.create(draft(frequency: Frequency.weekly, due: DateTime(2026, 12, 28)));
    await bills.skip(id);
    expect((await bills.byId(id))!.nextDue, DateTime(2027, 1, 4));
    expect(await db.query('transactions'), isEmpty);
    expect(() => bills.skip(999), throwsStateError);
  });

  test('update keeps the schedule unless due date, frequency or interval change', () async {
    final id = await bills.create(draft(due: DateTime(2027, 1, 31)));
    await bills.pay(id, amountSen: 100, walletId: kCashWalletId, paidAt: DateTime(2027, 1, 31));
    var b = (await bills.byId(id))!;
    expect(b.nextDue, DateTime(2027, 2, 28));

    // Same next due date: the 31st survives February.
    await bills.update(id, draft(name: 'TNB Rumah', sen: 18000, due: b.nextDue, remind: null));
    b = (await bills.byId(id))!;
    expect(b.name, 'TNB Rumah');
    expect(b.remindDaysBefore, isNull);
    expect(b.nextIndex, 1);
    expect(b.followingDue, DateTime(2027, 3, 31));

    // A new due date restarts the schedule from it.
    await bills.update(id, draft(due: DateTime(2027, 3, 10)));
    b = (await bills.byId(id))!;
    expect(b.nextIndex, 0);
    expect(b.nextDue, DateTime(2027, 3, 10));
    expect(b.followingDue, DateTime(2027, 4, 10));

    // A new interval restarts from the current due date.
    await bills.update(id, draft(due: DateTime(2027, 3, 10), interval: 3));
    expect((await bills.byId(id))!.followingDue, DateTime(2027, 6, 10));
    expect(() => bills.update(999, draft()), throwsStateError);
  });

  test('pause, resume and delete; payments are kept', () async {
    final id = await bills.create(draft());
    await bills.setActive(id, active: false);
    expect((await bills.byId(id))!.isActive, isFalse);
    await bills.setActive(id, active: true);
    final txId = await bills.pay(id, amountSen: 100, walletId: kCashWalletId, paidAt: DateTime(2027, 1, 31));
    await bills.delete(id);
    expect(await bills.byId(id), isNull);
    final row = (await db.query('transactions', where: 'id = ?', whereArgs: [txId])).single;
    expect(row['bill_id'], isNull);
  });

  test('editing a paid transaction keeps its bill link', () async {
    final id = await bills.create(draft());
    final txId = await bills.pay(id, amountSen: 100, walletId: kCashWalletId, paidAt: DateTime(2027, 1, 31));
    await TransactionRepository(db).update(
      txId,
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: 250,
        categoryId: billsCategory.id,
        walletId: kCashWalletId,
        occurredAt: DateTime(2027, 1, 31),
      ),
    );
    expect((await bills.payments(id)).single.amountSen, 250);
  });

  test('categories and wallets used by a bill cannot be deleted', () async {
    final categories = CategoryRepository(db);
    final custom = await categories.create(
      TransactionType.expense,
      const CategoryDraft(name: 'Streaming', iconKey: 'subscription', colorValue: 0),
    );
    final wallet = await WalletRepository(db)
        .create(const WalletDraft(kind: WalletKind.bank, name: 'CIMB', colorValue: 0, openingBalanceSen: 0));
    await bills.create(draft(name: 'Netflix', categoryId: custom, walletId: wallet));
    expect(() => categories.delete(custom), throwsA(isA<CategoryInUseException>()));
    expect(() => WalletRepository(db).delete(wallet), throwsA(isA<WalletInUseException>()));
    expect(await WalletRepository(db).usageCount(wallet), 1);
  });
}
