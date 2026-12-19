import 'dart:io';

import 'package:mybudgetly/core/database/app_database.dart';
import 'package:mybudgetly/core/database/default_categories.dart';
import 'package:mybudgetly/core/database/default_wallets.dart';
import 'package:mybudgetly/core/database/migrations.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  test('creates schema at the latest version', () async {
    expect(await db.getVersion(), Migrations.latestVersion);
    final tables = (await db.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'"))
        .map((r) => r['name'])
        .toSet();
    expect(
      tables,
      containsAll([
        'settings',
        'profile',
        'categories',
        'transactions',
        'budgets',
        'wallets',
        'transfers',
        'bills',
        'debts',
        'goals',
        'goal_entries',
        'savings_accounts',
        'savings_balances',
        'receipts',
        'assets',
        'asset_values',
      ]),
    );
  });

  test('seeds built-in income and expense categories', () async {
    final income = await db.query('categories', where: "type = 'income'");
    final expense = await db.query('categories', where: "type = 'expense'");
    // v1 seeds 5 + 10; v5 adds one of each for debts; v11 adds zakat.
    expect(income, hasLength(6));
    expect(expense, hasLength(12));
  });

  test('money column is INTEGER and rejects zero or negative amounts', () async {
    final columns = await db.rawQuery('PRAGMA table_info(transactions)');
    final amount = columns.firstWhere((c) => c['name'] == 'amount_sen');
    expect(amount['type'], 'INTEGER');

    final categoryId = (await db.query('categories', limit: 1)).first['id'];
    Future<int> insert(int sen) => db.insert('transactions', {
      'type': 'expense',
      'amount_sen': sen,
      'category_id': categoryId,
      'wallet_id': kCashWalletId,
      'occurred_at': 0,
      'created_at': 0,
      'updated_at': 0,
    });
    expect(() => insert(0), throwsA(isA<DatabaseException>()));
    expect(() => insert(-100), throwsA(isA<DatabaseException>()));
  });

  test('foreign keys are enforced', () async {
    expect(
      () => db.insert('transactions', {
        'type': 'expense',
        'amount_sen': 100,
        'category_id': 9999,
        'wallet_id': kCashWalletId,
        'occurred_at': 0,
        'created_at': 0,
        'updated_at': 0,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('only one profile row is allowed', () async {
    await db.insert('profile', {'id': 1, 'name': 'A', 'avatar_color': 0, 'created_at': 0, 'updated_at': 0});
    expect(
      () => db.insert('profile', {'id': 2, 'name': 'B', 'avatar_color': 0, 'created_at': 0, 'updated_at': 0}),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('DefaultCategories matches the v1, v5 and v11 seeds', () async {
    final rows = await db.query('categories', orderBy: 'sort_order');
    expect(
      rows.map((r) => (r['type'], r['system_key'], r['icon'], r['color'])).toList(),
      DefaultCategories.all,
    );
  });

  group('v2 budgets', () {
    Future<int> categoryId(String key) async =>
        (await db.query('categories', where: 'system_key = ?', whereArgs: [key])).first['id']! as int;

    Map<String, Object?> budget(int? categoryId, {int sen = 1000}) => {
      'category_id': categoryId,
      'amount_sen': sen,
      'start_month': 202612,
      'created_at': 0,
      'updated_at': 0,
    };

    test('allows one overall budget and one per category', () async {
      final food = await categoryId('food');
      await db.insert('budgets', budget(null));
      await db.insert('budgets', budget(food));
      expect(() => db.insert('budgets', budget(null)), throwsA(isA<DatabaseException>()));
      expect(() => db.insert('budgets', budget(food)), throwsA(isA<DatabaseException>()));
    });

    test('rejects non-positive amounts and invalid months', () async {
      expect(() => db.insert('budgets', budget(null, sen: 0)), throwsA(isA<DatabaseException>()));
      expect(
        () => db.insert('budgets', {...budget(null), 'start_month': 12}),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('budget is deleted with its category', () async {
      final id = await db.insert('categories', {
        'type': 'expense',
        'name': 'Kopi',
        'icon': 'coffee',
        'color': 0,
      });
      await db.insert('budgets', budget(id));
      await db.delete('categories', where: 'id = ?', whereArgs: [id]);
      expect(await db.query('budgets'), isEmpty);
    });
  });

  test('upgrades a v1 database to the latest version and keeps data', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('duitku_migration');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';

    final v1 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 1);
    final food = (await v1.query('categories', where: "system_key = 'food'")).first['id'];
    await v1.insert('transactions', {
      'type': 'expense',
      'amount_sen': 1250,
      'category_id': food,
      'occurred_at': 0,
      'created_at': 0,
      'updated_at': 0,
    });
    expect((await v1.rawQuery("SELECT name FROM sqlite_master WHERE name = 'budgets'")), isEmpty);
    await v1.close();

    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    expect(await latest.getVersion(), Migrations.latestVersion);
    expect((await latest.query('transactions')).single['amount_sen'], 1250);
    await latest.insert('budgets', {
      'category_id': food,
      'amount_sen': 5000,
      'start_month': 202612,
      'created_at': 0,
      'updated_at': 0,
    });
    expect(await latest.query('budgets'), hasLength(1));
  });

  group('v3 wallets and transfers', () {
    Future<int> foodId() async =>
        (await db.query('categories', where: "system_key = 'food'")).first['id']! as int;

    test('seeds the built-in Cash wallet matching DefaultWallets', () async {
      final row = (await db.query('wallets')).single;
      expect(row['id'], kCashWalletId);
      expect(row['system_key'], DefaultWallets.cashKey);
      expect(row['kind'], 'cash');
      expect(row['name'], isNull);
      expect(row['color'], DefaultWallets.cashColor);
      expect(row['opening_balance_sen'], 0);
    });

    test('opening balance is INTEGER and may be negative', () async {
      final columns = await db.rawQuery('PRAGMA table_info(wallets)');
      expect(columns.firstWhere((c) => c['name'] == 'opening_balance_sen')['type'], 'INTEGER');
      await db.insert('wallets', {
        'kind': 'credit_card',
        'name': 'Visa',
        'opening_balance_sen': -120000,
        'color': 0,
        'created_at': 0,
        'updated_at': 0,
      });
    });

    test('rejects unknown kinds, nameless custom wallets and missing wallets', () async {
      Map<String, Object?> wallet(String kind, String? name) => {
        'kind': kind,
        'name': name,
        'color': 0,
        'created_at': 0,
        'updated_at': 0,
      };
      expect(() => db.insert('wallets', wallet('crypto', 'X')), throwsA(isA<DatabaseException>()));
      expect(() => db.insert('wallets', wallet('bank', null)), throwsA(isA<DatabaseException>()));
      expect(
        () => db.insert('transactions', {
          'type': 'expense',
          'amount_sen': 100,
          'category_id': 1,
          'occurred_at': 0,
          'created_at': 0,
          'updated_at': 0,
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => db.insert('transactions', {
          'type': 'expense',
          'amount_sen': 100,
          'category_id': 1,
          'wallet_id': 999,
          'occurred_at': 0,
          'created_at': 0,
          'updated_at': 0,
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(await foodId(), isPositive);
    });

    test('transfers need a positive amount and two different wallets', () async {
      final bank = await db.insert('wallets', {
        'kind': 'bank',
        'name': 'Bank',
        'color': 0,
        'created_at': 0,
        'updated_at': 0,
      });
      Map<String, Object?> transfer(int from, int to, int sen) => {
        'from_wallet_id': from,
        'to_wallet_id': to,
        'amount_sen': sen,
        'occurred_at': 0,
        'created_at': 0,
        'updated_at': 0,
      };
      await db.insert('transfers', transfer(kCashWalletId, bank, 100));
      expect(() => db.insert('transfers', transfer(bank, bank, 100)), throwsA(isA<DatabaseException>()));
      expect(
        () => db.insert('transfers', transfer(kCashWalletId, bank, 0)),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => db.insert('transfers', transfer(kCashWalletId, 999, 100)),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  test('upgrades a v2 database to v3: existing transactions move to Cash', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('duitku_migration_v3');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';

    final v2 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 2);
    final food = (await v2.query('categories', where: "system_key = 'food'")).first['id'];
    final salary = (await v2.query('categories', where: "system_key = 'salary'")).first['id'];
    Future<int> insert(String type, Object? category, int sen, int at) => v2.insert('transactions', {
      'type': type,
      'amount_sen': sen,
      'category_id': category,
      'note': 'n$sen',
      'occurred_at': at,
      'created_at': 1,
      'updated_at': 2,
    });
    final a = await insert('income', salary, 500000, 1000);
    final b = await insert('expense', food, 1250, 2000);
    await v2.insert('budgets', {
      'category_id': food,
      'amount_sen': 5000,
      'start_month': 202612,
      'created_at': 0,
      'updated_at': 0,
    });
    await v2.close();

    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    expect(await latest.getVersion(), Migrations.latestVersion);

    final cash = (await latest.query('wallets')).single;
    expect(cash['system_key'], 'cash');
    final rows = await latest.query('transactions', orderBy: 'id');
    expect(rows.map((r) => r['id']), [a, b]);
    expect(rows.map((r) => r['wallet_id']).toSet(), {cash['id']});
    expect(rows.first['note'], 'n500000');
    expect(rows.first['created_at'], 1);
    expect(rows.last['occurred_at'], 2000);
    // Balance is unchanged: Cash opens at 0.
    expect(await WalletRepository(latest).totalBalance(), 500000 - 1250);
    expect(await latest.query('budgets'), hasLength(1));
    // Indexes are recreated and new ids continue after the old ones.
    final indexes = (await latest.rawQuery("SELECT name FROM sqlite_master WHERE type = 'index'"))
        .map((r) => r['name'])
        .toSet();
    expect(
      indexes,
      containsAll(['idx_transactions_occurred_at', 'idx_transactions_category', 'idx_transactions_wallet']),
    );
    final next = await latest.insert('transactions', {
      'type': 'expense',
      'amount_sen': 100,
      'category_id': food,
      'wallet_id': cash['id'],
      'occurred_at': 3000,
      'created_at': 0,
      'updated_at': 0,
    });
    expect(next, greaterThan(b));
    expect((await latest.rawQuery('PRAGMA foreign_key_check')), isEmpty);
  });

  group('v4 bills', () {
    Map<String, Object?> bill({
      String type = 'expense',
      String name = 'TNB',
      int sen = 1000,
      int category = 8,
      String frequency = 'monthly',
      int interval = 1,
      int start = 20270101,
      int? remind,
    }) => {
      'type': type,
      'name': name,
      'amount_sen': sen,
      'category_id': category,
      'wallet_id': kCashWalletId,
      'frequency': frequency,
      'interval_count': interval,
      'start_date': start,
      'remind_days': remind,
      'created_at': 0,
      'updated_at': 0,
    };

    test('constraints', () async {
      await db.insert('bills', bill());
      for (final bad in [
        bill(name: ' '),
        bill(sen: 0),
        bill(frequency: 'daily'),
        bill(interval: 0),
        bill(interval: 13),
        bill(start: 270101),
        bill(remind: 31),
        bill(category: 999),
      ]) {
        expect(() => db.insert('bills', bad), throwsA(isA<DatabaseException>()), reason: '$bad');
      }
      final columns = await db.rawQuery('PRAGMA table_info(bills)');
      expect(columns.firstWhere((c) => c['name'] == 'amount_sen')['type'], 'INTEGER');
    });

    test('deleting a bill clears the link on its payments', () async {
      final billId = await db.insert('bills', bill());
      final txId = await db.insert('transactions', {
        'type': 'expense',
        'amount_sen': 1000,
        'category_id': 8,
        'wallet_id': kCashWalletId,
        'bill_id': billId,
        'occurred_at': 0,
        'created_at': 0,
        'updated_at': 0,
      });
      await db.delete('bills', where: 'id = ?', whereArgs: [billId]);
      expect((await db.query('transactions', where: 'id = ?', whereArgs: [txId])).single['bill_id'], isNull);
    });
  });

  test('upgrades a v3 database to v4 and keeps transactions', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('duitku_migration_v4');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';

    final v3 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 3);
    final food = (await v3.query('categories', where: "system_key = 'food'")).first['id'];
    final txId = await v3.insert('transactions', {
      'type': 'expense',
      'amount_sen': 1250,
      'category_id': food,
      'wallet_id': kCashWalletId,
      'note': 'Nasi lemak',
      'occurred_at': 5,
      'created_at': 1,
      'updated_at': 2,
    });
    await v3.close();

    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    expect(await latest.getVersion(), Migrations.latestVersion);
    final row = (await latest.query('transactions')).single;
    expect(row['id'], txId);
    expect(row['note'], 'Nasi lemak');
    expect(row['bill_id'], isNull);
    expect(await latest.query('bills'), isEmpty);
    expect(await WalletRepository(latest).totalBalance(), -1250);
    expect((await latest.rawQuery('PRAGMA foreign_key_check')), isEmpty);
  });

  group('v5 debts', () {
    Future<int> categoryId(String key) async =>
        (await db.query('categories', where: 'system_key = ?', whereArgs: [key])).first['id']! as int;

    Future<Map<String, Object?>> debt({
      String direction = 'borrowed',
      String kind = 'car',
      String name = 'Car',
      String plan = 'flexible',
      int? balance = 1000,
      int? original = 1000,
      int rate = 0,
      int? term,
      int? dueDay,
      int? cardWalletId,
      int? category,
    }) async => {
      'direction': direction,
      'kind': kind,
      'name': name,
      'plan': plan,
      'balance_sen': balance,
      'original_sen': original,
      'balance_at': 0,
      'rate_bp': rate,
      'term_months': term,
      'due_day': dueDay,
      'category_id': category ?? await categoryId('debt_out'),
      'wallet_id': kCashWalletId,
      'card_wallet_id': cardWalletId,
      'created_at': 0,
      'updated_at': 0,
    };

    test('adds the debt categories after the v1 ones', () async {
      final rows = await db.query(
        'categories',
        where: "system_key IN ('debt_out', 'debt_in')",
        orderBy: 'sort_order',
      );
      expect(rows.map((r) => (r['type'], r['sort_order'])), [('expense', 15), ('income', 16)]);
    });

    test('constraints', () async {
      await db.insert('debts', await debt());
      for (final bad in [
        await debt(direction: 'owed'),
        await debt(kind: 'loan_shark'),
        await debt(name: '  '),
        await debt(plan: 'weekly'),
        await debt(balance: -1),
        await debt(original: 0),
        await debt(rate: 10001),
        await debt(term: 601),
        await debt(dueDay: 32),
        // A standalone debt needs a balance; a card debt follows its wallet.
        await debt(balance: null, original: null),
        await debt(cardWalletId: kCashWalletId),
        await debt(original: null),
        await debt(category: 999),
      ]) {
        expect(() => db.insert('debts', bad), throwsA(isA<DatabaseException>()), reason: '$bad');
      }
      await db.insert('debts', await debt(balance: null, original: null, cardWalletId: kCashWalletId));
      expect(
        () async =>
            db.insert('debts', await debt(balance: null, original: null, cardWalletId: kCashWalletId)),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('deleting a debt clears the link on transactions and bills', () async {
      final debtId = await db.insert('debts', await debt());
      final expense = await categoryId('debt_out');
      final txId = await db.insert('transactions', {
        'type': 'expense',
        'amount_sen': 100,
        'category_id': expense,
        'wallet_id': kCashWalletId,
        'debt_id': debtId,
        'occurred_at': 0,
        'created_at': 0,
        'updated_at': 0,
      });
      final billId = await db.insert('bills', {
        'type': 'expense',
        'name': 'Car',
        'amount_sen': 100,
        'category_id': expense,
        'wallet_id': kCashWalletId,
        'frequency': 'monthly',
        'start_date': 20270101,
        'debt_id': debtId,
        'created_at': 0,
        'updated_at': 0,
      });
      await db.delete('debts', where: 'id = ?', whereArgs: [debtId]);
      expect((await db.query('transactions', where: 'id = ?', whereArgs: [txId])).single['debt_id'], isNull);
      expect((await db.query('bills', where: 'id = ?', whereArgs: [billId])).single['debt_id'], isNull);
    });
  });

  test('upgrades a v4 database to v5 and keeps bills and custom categories', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('duitku_migration_v5');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';

    final v4 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 4);
    final custom = await v4.insert('categories', {
      'type': 'expense',
      'name': 'Kopi',
      'icon': 'coffee',
      'color': 0,
      'sort_order': 15,
    });
    final billId = await v4.insert('bills', {
      'type': 'expense',
      'name': 'TNB',
      'amount_sen': 15000,
      'category_id': custom,
      'wallet_id': kCashWalletId,
      'frequency': 'monthly',
      'start_date': 20270101,
      'created_at': 0,
      'updated_at': 0,
    });
    await v4.close();

    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    expect(await latest.getVersion(), Migrations.latestVersion);
    final bill = (await latest.query('bills')).single;
    expect(bill['id'], billId);
    expect(bill['debt_id'], isNull);
    expect(await latest.query('debts'), isEmpty);
    // New categories go after everything that existed, custom ones included.
    final added = await latest.query(
      'categories',
      where: "system_key IN ('debt_out', 'debt_in')",
      orderBy: 'sort_order',
    );
    expect(added.map((r) => r['sort_order']), [16, 17]);
    expect((await latest.rawQuery('PRAGMA foreign_key_check')), isEmpty);
  });

  group('v6 savings', () {
    Map<String, Object?> goal({String name = 'Raya', int target = 100000, int? date, int? wallet}) => {
      'kind': 'hari_raya',
      'name': name,
      'target_sen': target,
      'target_date': date,
      'wallet_id': wallet,
      'created_at': 0,
      'updated_at': 0,
    };

    Future<int> transfer(int to) => db.insert('transfers', {
      'from_wallet_id': kCashWalletId,
      'to_wallet_id': to,
      'amount_sen': 5000,
      'occurred_at': 0,
      'created_at': 0,
      'updated_at': 0,
    });

    Future<int> bank() =>
        db.insert('wallets', {'kind': 'bank', 'name': 'Bank', 'color': 0, 'created_at': 0, 'updated_at': 0});

    test('goal constraints', () async {
      await db.insert('goals', goal(date: 20270330));
      for (final bad in [
        goal(name: '  '),
        goal(target: 0),
        goal(date: 2027),
        {...goal(), 'kind': 'car'},
        goal(wallet: 999),
      ]) {
        expect(() => db.insert('goals', bad), throwsA(isA<DatabaseException>()), reason: '$bad');
      }
    });

    test('entries are non-zero, deleted with their goal or their transfer', () async {
      final wallet = await bank();
      final id = await db.insert('goals', goal(wallet: wallet));
      Future<int> entry(int sen, {int? transferId}) => db.insert('goal_entries', {
        'goal_id': id,
        'amount_sen': sen,
        'transfer_id': transferId,
        'occurred_at': 0,
        'created_at': 0,
      });
      expect(() => entry(0), throwsA(isA<DatabaseException>()));
      final t = await transfer(wallet);
      await entry(5000, transferId: t);
      await entry(-100);
      expect(
        () => entry(100, transferId: t),
        throwsA(isA<DatabaseException>()),
        reason: 'one entry per transfer',
      );
      await db.delete('transfers', where: 'id = ?', whereArgs: [t]);
      expect(await db.query('goal_entries'), hasLength(1));
      await db.delete('goals', where: 'id = ?', whereArgs: [id]);
      expect(await db.query('goal_entries'), isEmpty);
    });

    test('deleting the wallet a goal is kept in clears the link', () async {
      final wallet = await bank();
      await db.insert('goals', goal(wallet: wallet));
      await db.delete('wallets', where: 'id = ?', whereArgs: [wallet]);
      expect((await db.query('goals')).single['wallet_id'], isNull);
    });

    test('savings accounts and balances', () async {
      Future<int> account(String kind, {String? name}) =>
          db.insert('savings_accounts', {'kind': kind, 'name': name, 'created_at': 0, 'updated_at': 0});
      final asb = await account('asb');
      expect(() => account('other'), throwsA(isA<DatabaseException>()), reason: 'other needs a name');
      expect(() => account('unit_trust'), throwsA(isA<DatabaseException>()));
      await account('other', name: 'Gold');
      Future<int> balance(int sen, int day) => db.insert('savings_balances', {
        'account_id': asb,
        'balance_sen': sen,
        'recorded_on': day,
        'created_at': 0,
      });
      await balance(1000000, 20270101);
      expect(() => balance(2000000, 20270101), throwsA(isA<DatabaseException>()), reason: 'one per day');
      expect(() => balance(-1, 20270102), throwsA(isA<DatabaseException>()));
      await db.delete('savings_accounts', where: 'id = ?', whereArgs: [asb]);
      expect(await db.query('savings_balances'), isEmpty);
    });
  });

  test('upgrades a v5 database to v6 and keeps debts and transfers', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('duitku_migration_v6');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';

    final v5 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 5);
    final wallet = await v5.insert('wallets', {
      'kind': 'bank',
      'name': 'Bank',
      'color': 0,
      'created_at': 0,
      'updated_at': 0,
    });
    final transferId = await v5.insert('transfers', {
      'from_wallet_id': kCashWalletId,
      'to_wallet_id': wallet,
      'amount_sen': 5000,
      'occurred_at': 0,
      'created_at': 0,
      'updated_at': 0,
    });
    final category = (await v5.query('categories', where: "system_key = 'debt_out'")).single['id'];
    await v5.insert('debts', {
      'direction': 'borrowed',
      'kind': 'person',
      'name': 'Ali',
      'plan': 'flexible',
      'balance_sen': 10000,
      'original_sen': 10000,
      'balance_at': 0,
      'category_id': category,
      'wallet_id': kCashWalletId,
      'created_at': 0,
      'updated_at': 0,
    });
    await v5.close();

    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    expect(await latest.getVersion(), Migrations.latestVersion);
    expect((await latest.query('transfers')).single['id'], transferId);
    expect(await latest.query('debts'), hasLength(1));
    expect(await latest.query('goals'), isEmpty);
    expect(await latest.query('savings_accounts'), isEmpty);
    expect((await latest.rawQuery('PRAGMA foreign_key_check')), isEmpty);
  });

  group('v7 receipts', () {
    Future<int> tx() async {
      final food = (await db.query('categories', where: "system_key = 'food'")).single['id'];
      return db.insert('transactions', {
        'type': 'expense',
        'amount_sen': 1000,
        'category_id': food,
        'wallet_id': kCashWalletId,
        'occurred_at': 0,
        'created_at': 0,
        'updated_at': 0,
      });
    }

    Map<String, Object?> receipt(int txId, {String name = 'receipt_1.jpg', int size = 10}) => {
      'transaction_id': txId,
      'file_name': name,
      'size_bytes': size,
      'created_at': 0,
    };

    test('constraints and cascade with the transaction', () async {
      final id = await tx();
      await db.insert('receipts', receipt(id));
      for (final bad in [
        receipt(id), // same file name
        receipt(id, name: 'a.jp'),
        receipt(id, name: 'receipt_2.jpg', size: -1),
        receipt(999, name: 'receipt_3.jpg'),
      ]) {
        await expectLater(db.insert('receipts', bad), throwsA(isA<DatabaseException>()), reason: '$bad');
      }
      await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
      expect(await db.query('receipts'), isEmpty);
    });
  });

  test('upgrades from v6 to v7 keeping data', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('duitku_migration_v7');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';

    final v6 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 6);
    final food = (await v6.query('categories', where: "system_key = 'food'")).single['id'];
    final txId = await v6.insert('transactions', {
      'type': 'expense',
      'amount_sen': 2350,
      'category_id': food,
      'wallet_id': kCashWalletId,
      'occurred_at': 0,
      'created_at': 0,
      'updated_at': 0,
    });
    await v6.insert('goals', {
      'kind': 'other',
      'name': 'Laptop',
      'target_sen': 300000,
      'created_at': 0,
      'updated_at': 0,
    });
    await v6.close();

    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    expect(await latest.getVersion(), Migrations.latestVersion);
    expect((await latest.query('transactions')).single['id'], txId);
    expect(await latest.query('goals'), hasLength(1));
    expect(await latest.query('receipts'), isEmpty);
    expect((await latest.rawQuery('PRAGMA foreign_key_check')), isEmpty);
  });

  test('upgrades from v7 to v8: debts rebuilt, links and ids kept, new columns defaulted', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('duitku_migration_v8');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';

    final v7 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 7);
    final debtOut = (await v7.query('categories', where: "system_key = 'debt_out'")).single['id'];
    Map<String, Object?> debtRow(String name, {int? dueDay}) => {
      'direction': 'borrowed',
      'kind': 'car',
      'name': name,
      'plan': 'reducing',
      'balance_sen': 500000,
      'original_sen': 800000,
      'balance_at': 1000,
      'balance_after_id': 0,
      'rate_bp': 350,
      'payment_sen': 45000,
      'due_day': dueDay,
      'category_id': debtOut,
      'wallet_id': kCashWalletId,
      'created_at': 0,
      'updated_at': 0,
    };
    final car = await v7.insert('debts', debtRow('Car', dueDay: 7));
    final gone = await v7.insert('debts', debtRow('Gone'));
    await v7.delete('debts', where: 'id = ?', whereArgs: [gone]);
    final txId = await v7.insert('transactions', {
      'type': 'expense',
      'amount_sen': 45000,
      'category_id': debtOut,
      'wallet_id': kCashWalletId,
      'debt_id': car,
      'occurred_at': 2000,
      'created_at': 0,
      'updated_at': 0,
    });
    final billId = await v7.insert('bills', {
      'type': 'expense',
      'name': 'Car',
      'amount_sen': 45000,
      'category_id': debtOut,
      'wallet_id': kCashWalletId,
      'frequency': 'monthly',
      'start_date': 20270107,
      'debt_id': car,
      'created_at': 0,
      'updated_at': 0,
    });
    await v7.close();

    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    expect(await latest.getVersion(), Migrations.latestVersion);
    final row = (await latest.query('debts')).single;
    expect(row['id'], car);
    expect(row['name'], 'Car');
    expect(row['balance_sen'], 500000);
    expect(row['original_sen'], 800000);
    expect(row['due_day'], 7);
    expect(row['frequency'], 'monthly');
    expect(row['interval_count'], 1);
    expect(row['extra_allowed'], 1);
    expect(row['is_archived'], 0);
    expect(row['creditor'], isNull);
    expect(row['first_due'], isNull);
    // ON DELETE SET NULL did not wipe the links while the table was rebuilt.
    expect((await latest.query('transactions', where: 'id = ?', whereArgs: [txId])).single['debt_id'], car);
    expect((await latest.query('bills', where: 'id = ?', whereArgs: [billId])).single['debt_id'], car);
    expect(await latest.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    // The id counter survived: a new debt never reuses the deleted one's id.
    final next = await latest.insert('debts', {...debtRow('New'), 'kind': 'business'});
    expect(next, greaterThan(gone));
    // Deleting a debt still clears links (the rebuilt table keeps the foreign keys working).
    await latest.delete('debts', where: 'id = ?', whereArgs: [car]);
    expect(
      (await latest.query('transactions', where: 'id = ?', whereArgs: [txId])).single['debt_id'],
      isNull,
    );
  });

  group('v8 debt columns', () {
    test('constraints', () async {
      final debtOut = (await db.query('categories', where: "system_key = 'debt_out'")).single['id'];
      Map<String, Object?> row([Map<String, Object?> extra = const {}]) => {
        'direction': 'borrowed',
        'kind': 'business',
        'name': 'Stock loan',
        'plan': 'flexible',
        'balance_sen': 1000,
        'original_sen': 1000,
        'balance_at': 0,
        'category_id': debtOut,
        'wallet_id': kCashWalletId,
        'created_at': 0,
        'updated_at': 0,
        ...extra,
      };
      await db.insert(
        'debts',
        row({'creditor': 'Bank Rakyat', 'first_due': 20270115, 'frequency': 'weekly'}),
      );
      for (final bad in [
        {'frequency': 'daily'},
        {'interval_count': 0},
        {'interval_count': 13},
        {'first_due': 123},
        {'extra_allowed': 2},
        {'is_archived': 5},
        {'priority': -1},
        {'creditor': ''},
        {'type_label': 'x' * 31},
        {'note': 'x' * 501},
      ]) {
        expect(() => db.insert('debts', row(bad)), throwsA(isA<DatabaseException>()), reason: '$bad');
      }
    });
  });

  Future<Database> upgradeFromV8(Future<void> Function(Database v8) seed) async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('mybudgetly_migration_v9');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';
    final v8 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 8);
    await seed(v8);
    await v8.close();
    final latest = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(latest.close);
    return latest;
  }

  Future<Map<String, String>> settingsOf(Database db) async => {
    for (final r in await db.query('settings')) r['key']! as String: r['value']! as String,
  };

  test('upgrades from v8 to v9: savings rebuilt with every balance and id kept, Malaysia inferred', () async {
    late int asb;
    late int gone;
    final db = await upgradeFromV8((v8) async {
      await v8.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
      asb = await v8.insert('savings_accounts', {'kind': 'asb', 'created_at': 0, 'updated_at': 0});
      gone = await v8.insert('savings_accounts', {'kind': 'epf', 'created_at': 0, 'updated_at': 0});
      await v8.insert('savings_balances', {
        'account_id': asb,
        'balance_sen': 100000,
        'recorded_on': 20261101,
        'created_at': 0,
      });
      await v8.insert('savings_balances', {
        'account_id': asb,
        'balance_sen': 120000,
        'recorded_on': 20261201,
        'created_at': 0,
      });
      await v8.delete('savings_accounts', where: 'id = ?', whereArgs: [gone]);
      await v8.insert('goals', {
        'kind': 'hajj',
        'name': 'Haji',
        'target_sen': 1000000,
        'created_at': 0,
        'updated_at': 0,
      });
    });
    expect(await db.getVersion(), Migrations.latestVersion);
    expect((await db.query('savings_accounts')).single['id'], asb);
    final balances = await db.query('savings_balances', orderBy: 'recorded_on');
    expect(balances.map((r) => r['balance_sen']), [100000, 120000]);
    // Deleted ids are never handed out again.
    final next = await db.insert('savings_accounts', {
      'kind': 'retirement',
      'created_at': 0,
      'updated_at': 0,
    });
    expect(next, greaterThan(gone));
    // Deleting an account still removes its balances.
    await db.delete('savings_accounts', where: 'id = ?', whereArgs: [asb]);
    expect(await db.query('savings_balances'), isEmpty);
    final settings = await settingsOf(db);
    expect(settings['country'], 'MY');
    expect(settings['islamic_options'], 'true');
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('v9 infers nothing for a new install or another currency', () async {
    final fresh = await upgradeFromV8((_) async {});
    expect(await settingsOf(fresh), isNot(contains('country')));
    final euro = await upgradeFromV8((v8) async {
      await v8.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
      await v8.insert('settings', {'key': 'currency', 'value': 'EUR'});
    });
    final s = await settingsOf(euro);
    expect(s, isNot(contains('country')));
    expect(s, isNot(contains('islamic_options')));
  });

  test('v9 savings kinds: universal kinds allowed, unknown refused, other still needs a name', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    for (final kind in ['retirement', 'investment', 'fixed_deposit', 'education', 'asb', 'tabung_haji']) {
      await db.insert('savings_accounts', {'kind': kind, 'created_at': 0, 'updated_at': 0});
    }
    expect(
      () => db.insert('savings_accounts', {'kind': 'crypto', 'created_at': 0, 'updated_at': 0}),
      throwsA(isA<DatabaseException>()),
    );
    expect(
      () => db.insert('savings_accounts', {'kind': 'other', 'created_at': 0, 'updated_at': 0}),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('upgrades from v9 to v10: asset tables added, everything else kept', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('mybudgetly_migration_v10');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';
    final v9 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 9);
    final account = await v9.insert('savings_accounts', {'kind': 'epf', 'created_at': 0, 'updated_at': 0});
    await v9.insert('savings_balances', {
      'account_id': account,
      'balance_sen': 5000000,
      'recorded_on': 20261201,
      'created_at': 0,
    });
    await v9.close();
    final db = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(db.close);
    expect(await db.getVersion(), Migrations.latestVersion);
    expect((await db.query('savings_balances')).single['balance_sen'], 5000000);
    expect(await db.query('assets'), isEmpty);
    final house = await db.insert('assets', {
      'kind': 'property',
      'name': 'House',
      'created_at': 0,
      'updated_at': 0,
    });
    await db.insert('asset_values', {
      'asset_id': house,
      'value_sen': 1,
      'recorded_on': 20261201,
      'created_at': 0,
    });
    // One value per asset and day.
    expect(
      () => db.insert('asset_values', {
        'asset_id': house,
        'value_sen': 2,
        'recorded_on': 20261201,
        'created_at': 0,
      }),
      throwsA(isA<DatabaseException>()),
    );
    // Deleting an asset deletes its values.
    await db.delete('assets', where: 'id = ?', whereArgs: [house]);
    expect(await db.query('asset_values'), isEmpty);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('v10 asset constraints', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    Future<int> asset(String kind, String name) =>
        db.insert('assets', {'kind': kind, 'name': name, 'created_at': 0, 'updated_at': 0});
    for (final kind in [
      'property',
      'vehicle',
      'investment',
      'gold',
      'business',
      'valuables',
      'other_asset',
      'loan',
      'other_liability',
    ]) {
      await asset(kind, kind);
    }
    expect(() => asset('crypto', 'x'), throwsA(isA<DatabaseException>()));
    expect(() => asset('gold', '   '), throwsA(isA<DatabaseException>()));
    final id = await asset('gold', 'Coins');
    expect(
      () => db.insert('asset_values', {
        'asset_id': id,
        'value_sen': -1,
        'recorded_on': 20261201,
        'created_at': 0,
      }),
      throwsA(isA<DatabaseException>()),
    );
    expect(
      () => db.insert('asset_values', {
        'asset_id': 9999,
        'value_sen': 1,
        'recorded_on': 20261201,
        'created_at': 0,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('upgrades from v10 to v11: zakat category and Islamic financing flag, nothing else changes', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('mybudgetly_migration_v11');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/upgrade.db';
    final v10 = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 10);
    final debtOut = (await v10.query('categories', where: "system_key = 'debt_out'")).single['id']! as int;
    final custom = await v10.insert('categories', {
      'type': 'expense',
      'name': 'Zakat (mine)',
      'icon': 'charity',
      'color': 0xFF000000,
      'sort_order': 40,
    });
    final debt = await v10.insert('debts', {
      'direction': 'borrowed',
      'kind': 'home',
      'name': 'Home financing',
      'plan': 'reducing',
      'balance_sen': 30000000,
      'original_sen': 40000000,
      'balance_at': 0,
      'rate_bp': 420,
      'category_id': debtOut,
      'wallet_id': kCashWalletId,
      'created_at': 0,
      'updated_at': 0,
    });
    await v10.close();

    final db = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(db.close);
    expect(await db.getVersion(), Migrations.latestVersion);
    final row = (await db.query('debts', where: 'id = ?', whereArgs: [debt])).single;
    expect(row['is_islamic'], 0);
    expect(row['rate_bp'], 420);
    final zakat = (await db.query('categories', where: "system_key = 'zakat'")).single;
    expect(zakat['type'], 'expense');
    expect(zakat['icon'], 'charity');
    expect(zakat['is_archived'], 0);
    // Added after every existing category, including the user's own.
    expect(zakat['sort_order'], 41);
    expect(
      (await db.query('categories', where: 'id = ?', whereArgs: [custom])).single['name'],
      'Zakat (mine)',
    );
    await db.update('debts', {'is_islamic': 1}, where: 'id = ?', whereArgs: [debt]);
    expect(
      () => db.update('debts', {'is_islamic': 2}, where: 'id = ?', whereArgs: [debt]),
      throwsA(isA<DatabaseException>()),
    );
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });
}
