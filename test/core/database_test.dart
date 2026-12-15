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
}
