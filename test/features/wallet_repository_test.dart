import 'package:mybudgetly/features/budgets/data/budget_repository.dart';
import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/transfer_repository.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/transfer.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';

import 'dart:math';

import 'package:mybudgetly/features/reports/domain/report.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late WalletRepository wallets;
  late TransferRepository transfers;
  late TransactionRepository transactions;
  late Category salary;
  late Category food;

  setUp(() async {
    db = await openTestDatabase();
    wallets = WalletRepository(db);
    transfers = TransferRepository(db);
    transactions = TransactionRepository(db);
    salary = (await transactions.categories(TransactionType.income))
        .firstWhere((c) => c.systemKey == 'salary');
    food = (await transactions.categories(TransactionType.expense)).firstWhere((c) => c.systemKey == 'food');
  });
  tearDown(() => db.close());

  Future<int> bank({int opening = 0, String name = 'Maybank'}) => wallets.create(
    WalletDraft(kind: WalletKind.bank, name: name, colorValue: 0xFF3B82F6, openingBalanceSen: opening),
  );

  Future<int> record(Category c, int sen, int walletId, DateTime at) => transactions.insert(
    TransactionDraft(type: c.type, amountSen: sen, categoryId: c.id, walletId: walletId, occurredAt: at),
  );

  Future<int> move(int from, int to, int sen, DateTime at, {String? note}) => transfers.insert(
    TransferDraft(fromWalletId: from, toWalletId: to, amountSen: sen, occurredAt: at, note: note),
  );

  Future<Map<int, int>> balanceMap() async => {
    for (final b in await wallets.balances()) b.wallet.id: b.balanceSen,
  };

  test('a fresh database has only the built-in Cash wallet', () async {
    final active = await wallets.active();
    expect(active, hasLength(1));
    expect(active.single.isSystem, isTrue);
    expect(active.single.kind, WalletKind.cash);
    expect(await wallets.totalBalance(), 0);
  });

  test('create, rename, reorder and read back', () async {
    final id = await bank(opening: 150000, name: '  Maybank  ');
    var w = await wallets.byId(id);
    expect(w!.customName, 'Maybank');
    expect(w.openingBalanceSen, 150000);
    expect(w.sortOrder, 1);

    await wallets.update(
      id,
      const WalletDraft(kind: WalletKind.ewallet, name: 'TNG', colorValue: 1, openingBalanceSen: 2000),
    );
    w = await wallets.byId(id);
    expect(w!.kind, WalletKind.ewallet);
    expect(w.customName, 'TNG');
    expect(w.openingBalanceSen, 2000);

    await wallets.reorder([id, kCashWalletId]);
    expect((await wallets.active()).map((w) => w.id), [id, kCashWalletId]);

    // Custom wallets need a name; the Cash wallet can keep its translation.
    expect(
      () => wallets.create(
        const WalletDraft(kind: WalletKind.bank, name: ' ', colorValue: 0, openingBalanceSen: 0),
      ),
      throwsArgumentError,
    );
    expect(
      () => wallets.update(
        id,
        const WalletDraft(kind: WalletKind.bank, name: null, colorValue: 0, openingBalanceSen: 0),
      ),
      throwsArgumentError,
    );
    await wallets.update(
      kCashWalletId,
      const WalletDraft(kind: WalletKind.cash, name: 'Dompet', colorValue: 0, openingBalanceSen: 0),
    );
    expect((await wallets.byId(kCashWalletId))!.isRenamed, isTrue);
    await wallets.resetName(kCashWalletId);
    expect((await wallets.byId(kCashWalletId))!.customName, isNull);
  });

  test('balances add opening balance, income, expenses and transfers exactly', () async {
    final maybank = await bank(opening: 100000);
    final card = await wallets.create(
      const WalletDraft(kind: WalletKind.creditCard, name: 'Visa', colorValue: 0, openingBalanceSen: -50000),
    );
    final at = DateTime(2026, 12, 10);
    await record(salary, 500000, maybank, at);
    await record(food, 1250, kCashWalletId, at);
    await record(food, 8990, card, at);
    await move(maybank, kCashWalletId, 20000, at);
    await move(maybank, card, 50000, at); // Pay off the card.
    // Ten transfers of RM 0.10 must total exactly RM 1.00.
    for (var i = 0; i < 10; i++) {
      await move(kCashWalletId, maybank, 10, at);
    }

    final balances = await balanceMap();
    expect(balances[maybank], 100000 + 500000 - 20000 - 50000 + 100);
    expect(balances[kCashWalletId], -1250 + 20000 - 100);
    expect(balances[card], -50000 - 8990 + 50000);
    // Transfers cancel out in the total.
    expect(await wallets.totalBalance(), 100000 - 50000 + 500000 - 1250 - 8990);
    expect(balances.values.fold<int>(0, (s, v) => s + v), await wallets.totalBalance());
  });

  test('transfers are not income, expenses or budget spending', () async {
    final maybank = await bank();
    const month = (year: 2026, month: 12);
    final at = DateTime(2026, 12, 10);
    await record(food, 3000, kCashWalletId, at);
    await move(maybank, kCashWalletId, 70000, at);

    final totals = await transactions.monthTotals(month);
    expect(totals.incomeSen, 0);
    expect(totals.expenseSen, 3000);
    expect(await transactions.categoryTotals(month, TransactionType.expense), hasLength(1));

    final budgets = BudgetRepository(db);
    await budgets.create(
      const BudgetDraft(categoryId: null, amountSen: 10000, rollover: false),
      startMonth: month,
    );
    final status = (await budgets.statuses(month)).single;
    expect(status.spentSen, 3000);
  });

  test('filters transactions and transfers by wallet and month', () async {
    final maybank = await bank();
    await record(food, 100, kCashWalletId, DateTime(2026, 12, 1));
    await record(food, 200, maybank, DateTime(2026, 12, 2));
    await record(food, 300, maybank, DateTime(2026, 11, 30, 23, 59));
    await move(kCashWalletId, maybank, 400, DateTime(2026, 12, 3));
    await move(kCashWalletId, maybank, 500, DateTime(2027, 1, 1));

    const dec = (year: 2026, month: 12);
    expect((await transactions.inMonth(dec)).map((t) => t.amountSen), [200, 100]);
    expect((await transactions.inMonth(dec, walletId: maybank)).map((t) => t.amountSen), [200]);
    expect((await transactions.inMonth(dec, walletId: kCashWalletId)).single.wallet.isSystem, isTrue);

    final decTransfers = await transfers.inMonth(dec, walletId: maybank);
    expect(decTransfers.single.amountSen, 400);
    expect(decTransfers.single.signedFor(maybank), 400);
    expect(decTransfers.single.signedFor(kCashWalletId), -400);
    expect(await transfers.inMonth(dec, walletId: 999), isEmpty);
    expect((await transfers.inMonth((year: 2027, month: 1))).single.amountSen, 500);
  });

  test('transfer update, delete and validation', () async {
    final maybank = await bank();
    final at = DateTime(2026, 12, 5, 9);
    final id = await move(kCashWalletId, maybank, 1000, at, note: '  ATM  ');
    var t = await transfers.byId(id);
    expect(t!.note, 'ATM');
    expect(t.from.id, kCashWalletId);
    expect(t.to.id, maybank);
    expect(t.occurredAt, at);

    await transfers.update(
      id,
      TransferDraft(fromWalletId: maybank, toWalletId: kCashWalletId, amountSen: 2500, occurredAt: at),
    );
    t = await transfers.byId(id);
    expect(t!.from.id, maybank);
    expect(t.amountSen, 2500);
    expect(t.note, isNull);

    expect(() => move(maybank, maybank, 100, at), throwsArgumentError);
    expect(() => move(maybank, kCashWalletId, 0, at), throwsArgumentError);
    expect(() => move(maybank, 999, 100, at), throwsArgumentError);
    expect(
      () => transfers.update(
        999,
        TransferDraft(fromWalletId: maybank, toWalletId: kCashWalletId, amountSen: 1, occurredAt: at),
      ),
      throwsStateError,
    );

    await transfers.delete(id);
    expect(await transfers.byId(id), isNull);
    expect((await balanceMap())[maybank], 0);
  });

  test('transactions need an existing wallet', () async {
    expect(() => record(food, 100, 999, DateTime(2026, 12, 1)), throwsArgumentError);
  });

  test('archive keeps history and total; the last active wallet cannot be archived', () async {
    final maybank = await bank(opening: 5000);
    await record(food, 1000, maybank, DateTime(2026, 12, 1));
    await wallets.setArchived(maybank, archived: true);
    expect((await wallets.active()).map((w) => w.id), [kCashWalletId]);
    expect((await wallets.archived()).single.id, maybank);
    expect(await wallets.totalBalance(), 4000);
    expect((await transactions.inMonth((year: 2026, month: 12))).single.wallet.isArchived, isTrue);

    expect(() => wallets.setArchived(kCashWalletId, archived: true), throwsA(isA<LastWalletException>()));
    await wallets.setArchived(maybank, archived: false);
    await wallets.setArchived(kCashWalletId, archived: true);
    expect((await wallets.active()).single.id, maybank);
  });

  test('only unused custom wallets can be deleted', () async {
    final used = await bank(name: 'Used');
    final moved = await bank(name: 'Moved');
    final unused = await bank(name: 'Unused');
    await record(food, 100, used, DateTime(2026, 12, 1));
    await move(kCashWalletId, moved, 100, DateTime(2026, 12, 1));

    expect(await wallets.usageCount(used), 1);
    expect(() => wallets.delete(used), throwsA(isA<WalletInUseException>()));
    expect(() => wallets.delete(moved), throwsA(isA<WalletInUseException>()));
    expect(() => wallets.delete(kCashWalletId), throwsStateError);
    await wallets.delete(unused);
    expect(await wallets.byId(unused), isNull);
  });

  test('deleting the only other active wallet is refused', () async {
    final only = await bank();
    await wallets.setArchived(kCashWalletId, archived: true);
    expect(() => wallets.delete(only), throwsA(isA<LastWalletException>()));
  });

  test('opening balances are limited to the money range', () async {
    expect(() => bank(opening: 100000000000), throwsArgumentError);
    expect(await bank(opening: -99999999999), isPositive);
  });

  test('pre-launch audit: balances, monthly totals and reports agree to the sen', () async {
    final rng = Random(20261216);
    final card = await wallets.create(
      const WalletDraft(
        kind: WalletKind.creditCard,
        name: 'Card',
        colorValue: 0xFF000000,
        openingBalanceSen: -123456,
      ),
    );
    final ids = [kCashWalletId, await bank(opening: 987654), card];
    final opening = {kCashWalletId: 0, ids[1]: 987654, card: -123456};
    final expected = Map.of(opening);
    final income = <int, int>{}; // month -> sen
    final expense = <int, int>{};
    for (var i = 0; i < 400; i++) {
      final month = 1 + rng.nextInt(3);
      final at = DateTime(2026, month, 1 + rng.nextInt(28), rng.nextInt(24), rng.nextInt(60));
      final sen = 1 + rng.nextInt(5000000);
      final wallet = ids[rng.nextInt(ids.length)];
      switch (rng.nextInt(3)) {
        case 0:
          await record(salary, sen, wallet, at);
          expected[wallet] = expected[wallet]! + sen;
          income[month] = (income[month] ?? 0) + sen;
        case 1:
          await record(food, sen, wallet, at);
          expected[wallet] = expected[wallet]! - sen;
          expense[month] = (expense[month] ?? 0) + sen;
        default:
          final to = ids[(ids.indexOf(wallet) + 1 + rng.nextInt(ids.length - 1)) % ids.length];
          await move(wallet, to, sen, at);
          expected[wallet] = expected[wallet]! - sen;
          expected[to] = expected[to]! + sen;
      }
    }

    // Every wallet, and the total: opening + income - expenses + transfers in - out.
    expect(await balanceMap(), expected);
    final total = expected.values.reduce((a, b) => a + b);
    expect(await wallets.totalBalance(), total);
    final allIncome = income.values.reduce((a, b) => a + b);
    final allExpense = expense.values.reduce((a, b) => a + b);
    // Transfers move money between wallets and never change the total.
    expect(total, opening.values.reduce((a, b) => a + b) + allIncome - allExpense);

    for (var month = 1; month <= 3; month++) {
      final key = (year: 2026, month: month);
      final totals = await transactions.monthTotals(key);
      expect(totals.incomeSen, income[month] ?? 0, reason: 'income $month');
      expect(totals.expenseSen, expense[month] ?? 0, reason: 'expense $month');
      final byCategory = await transactions.categoryTotals(key, TransactionType.expense);
      expect(byCategory.fold<int>(0, (a, c) => a + c.totalSen), expense[month] ?? 0);
      final range = DateRange(DateTime(2026, month), DateTime(2026, month + 1));
      final report = Report(
        range: range,
        transactions: await transactions.search(TransactionQuery(start: range.start, end: range.end)),
        today: DateTime(2026, 4, 1),
      );
      expect(report.incomeSen, income[month] ?? 0, reason: 'report income $month');
      expect(report.expenseSen, expense[month] ?? 0, reason: 'report expense $month');
    }
  });
}
