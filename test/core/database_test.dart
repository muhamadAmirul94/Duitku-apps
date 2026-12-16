import 'dart:io';

import 'package:duitku/core/database/app_database.dart';
import 'package:duitku/core/database/default_categories.dart';
import 'package:duitku/core/database/migrations.dart';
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
    expect(tables, containsAll(['settings', 'profile', 'categories', 'transactions']));
  });

  test('seeds built-in income and expense categories', () async {
    final income = await db.query('categories', where: "type = 'income'");
    final expense = await db.query('categories', where: "type = 'expense'");
    expect(income, hasLength(5));
    expect(expense, hasLength(10));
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

  test('DefaultCategories matches the v1 seed', () async {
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
}
