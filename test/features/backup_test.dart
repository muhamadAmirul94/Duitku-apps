import 'dart:math';
import 'dart:typed_data';

import 'package:mybudgetly/core/database/app_database.dart';
import 'package:mybudgetly/core/database/migrations.dart';
import 'package:mybudgetly/features/backup/data/backup_repository.dart';
import 'package:mybudgetly/features/backup/domain/backup_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/seed.dart';
import '../helpers/test_app.dart';

BackupContents sample({int schema = 7}) => BackupContents(
  createdAt: DateTime(2026, 12, 16, 10, 30),
  appVersion: '0.9.0',
  schemaVersion: schema,
  tables: {
    'settings': const BackupTable(
      columns: ['key', 'value'],
      rows: [
        ['language', 'ms'],
      ],
    ),
    'transactions': const BackupTable(
      columns: ['id', 'amount_sen', 'note'],
      rows: [
        [1, 1590, 'Nasi kandar'],
        [2, 450000, null],
      ],
    ),
  },
  receipts: {'receipt_1_aaaa.jpg': Uint8List.fromList(kTinyPng)},
);

void main() {
  group('BackupCodec', () {
    test('round trip keeps tables, rows, receipts and metadata', () async {
      final bytes = await BackupCodec.encode(sample(), 'kucing-oren-123', iterations: kTestKdfIterations);
      expect(BackupCodec.looksLikeBackup(bytes), isTrue);
      final back = await BackupCodec.decode(bytes, 'kucing-oren-123');
      expect(back.createdAt, DateTime(2026, 12, 16, 10, 30));
      expect(back.appVersion, '0.9.0');
      expect(back.schemaVersion, 7);
      expect(back.tables.keys, ['settings', 'transactions']);
      expect(back.tables['transactions']!.columns, ['id', 'amount_sen', 'note']);
      expect(back.tables['transactions']!.rows, [
        [1, 1590, 'Nasi kandar'],
        [2, 450000, null],
      ]);
      expect(back.count('transactions'), 2);
      expect(back.receipts.keys, ['receipt_1_aaaa.jpg']);
      expect(back.receipts.values.single, kTinyPng);
    });

    test('nothing readable is left in the file', () async {
      final bytes = await BackupCodec.encode(sample(), 'kucing-oren-123', iterations: kTestKdfIterations);
      final text = String.fromCharCodes(bytes);
      expect(text.contains('Nasi kandar'), isFalse);
      expect(text.contains('transactions'), isFalse);
      expect(text.contains('IHDR'), isFalse); // the PNG chunk name
    });

    test('a fresh salt and nonce each time', () async {
      final a = await BackupCodec.encode(sample(), 'kucing-oren-123', iterations: kTestKdfIterations);
      final b = await BackupCodec.encode(sample(), 'kucing-oren-123', iterations: kTestKdfIterations);
      expect(a.sublist(13, 41), isNot(b.sublist(13, 41)));
    });

    test('a wrong password is reported as such', () async {
      final bytes = await BackupCodec.encode(sample(), 'kucing-oren-123', iterations: kTestKdfIterations);
      await expectLater(BackupCodec.decode(bytes, 'kucing-oren-124'), throwsA(isA<BackupWrongPassword>()));
    });

    test('any changed byte, in the header or the data, is detected', () async {
      final bytes = await BackupCodec.encode(sample(), 'kucing-oren-123', iterations: kTestKdfIterations);
      for (final i in [20, 35, 60, bytes.length - 1]) {
        final copy = Uint8List.fromList(bytes)..[i] ^= 1;
        await expectLater(BackupCodec.decode(copy, 'kucing-oren-123'), throwsA(isA<BackupWrongPassword>()));
      }
    });

    test('other files are not backups', () async {
      final rnd = Random(3);
      final junk = Uint8List.fromList(List.generate(500, (_) => rnd.nextInt(256)));
      expect(BackupCodec.looksLikeBackup(junk), isFalse);
      expect(BackupCodec.looksLikeBackup(Uint8List(0)), isFalse);
      await expectLater(BackupCodec.decode(junk, 'x'), throwsA(isA<BackupNotRecognised>()));
    });

    test('a newer file format is refused', () async {
      final bytes = await BackupCodec.encode(sample(), 'kucing-oren-123', iterations: kTestKdfIterations);
      bytes[8] = 2;
      await expectLater(BackupCodec.decode(bytes, 'kucing-oren-123'), throwsA(isA<BackupTooNew>()));
    });
  });

  group('BackupRepository', () {
    late Database source;
    late Database target;

    setUp(() async {
      source = await openTestDatabase();
      await seedFinances(source);
      target = await openSeparateDatabase();
    });
    tearDown(() async {
      await source.close();
      await target.close();
    });

    BackupRepository repo(Database db) => BackupRepository(db, scratchFactory: databaseFactoryFfiNoIsolate);

    BackupContents contents(Map<String, BackupTable> tables, {int schema = 0}) => BackupContents(
      createdAt: DateTime(2026, 12, 16),
      appVersion: '0.9.0',
      schemaVersion: schema == 0 ? Migrations.latestVersion : schema,
      tables: tables,
    );

    test('reads every table, and restores them exactly into another database', () async {
      final house = await source.insert('assets', {
        'kind': 'property',
        'name': 'House',
        'created_at': 0,
        'updated_at': 0,
      });
      await source.insert('asset_values', {
        'asset_id': house,
        'value_sen': 40000000,
        'recorded_on': 20261201,
        'created_at': 0,
      });
      final tables = await repo(source).readAll(includeReceipts: true);
      expect(
        tables.keys,
        containsAll([
          'transactions',
          'wallets',
          'categories',
          'transfers',
          'goals',
          'goal_entries',
          'receipts',
          'assets',
          'asset_values',
        ]),
      );
      expect(tables['asset_values']!.rows, hasLength(1));
      expect(tables.keys.where((t) => t.startsWith('sqlite_')), isEmpty);
      expect(tables['transactions']!.rows, hasLength(2));

      // The target already has its own data, which must all be replaced.
      await target.insert('settings', {'key': 'language', 'value': 'ms'});
      await repo(target).replaceAll(contents(tables));

      final after = await repo(target).readAll(includeReceipts: true);
      for (final name in tables.keys) {
        expect(after[name]!.rows, tables[name]!.rows, reason: name);
      }
      expect((await target.rawQuery('PRAGMA foreign_key_check')), isEmpty);
    });

    test('without receipts, the receipts table is left empty', () async {
      final tables = await repo(source).readAll(includeReceipts: false);
      expect(tables['receipts']!.rows, isEmpty);
      expect(tables['transactions']!.rows, hasLength(2));
    });

    test('a backup from an older version is upgraded on restore', () async {
      // A v6 database (before receipts) with data in it.
      sqfliteFfiInit();
      final dir = await databaseFactoryFfiNoIsolate.getDatabasesPath();
      final path = '$dir/backup_v6_${DateTime.now().microsecondsSinceEpoch}.db';
      final old = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 6);
      await old.insert('settings', {'key': 'language', 'value': 'ms'});
      final cat = (await old.query('categories', where: "system_key = 'food'")).single['id']! as int;
      await old.insert('transactions', {
        'type': 'expense',
        'amount_sen': 990,
        'category_id': cat,
        'wallet_id': kCashWalletId,
        'occurred_at': 1,
        'created_at': 1,
        'updated_at': 1,
      });
      final tables = await repo(old).readAll(includeReceipts: true);
      expect(tables.containsKey('receipts'), isFalse);
      await old.close();
      await databaseFactoryFfiNoIsolate.deleteDatabase(path);

      await repo(target).replaceAll(contents(tables, schema: 6));
      final rows = await target.query('transactions');
      expect(rows.single['amount_sen'], 990);
      expect(await target.query('receipts'), isEmpty);
      expect((await target.query('settings')).single['value'], 'ms');
    });

    test('a 1.0.x backup (version 7) with debts restores into version 8 with links kept', () async {
      sqfliteFfiInit();
      final dir = await databaseFactoryFfiNoIsolate.getDatabasesPath();
      final path = '$dir/backup_v7_${DateTime.now().microsecondsSinceEpoch}.db';
      final old = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate, version: 7);
      final debtOut = (await old.query('categories', where: "system_key = 'debt_out'")).single['id'];
      final debt = await old.insert('debts', {
        'direction': 'borrowed',
        'kind': 'personal',
        'name': 'Loan',
        'plan': 'reducing',
        'balance_sen': 500000,
        'original_sen': 500000,
        'balance_at': 1000,
        'balance_after_id': 0,
        'rate_bp': 650,
        'payment_sen': 45000,
        'due_day': 10,
        'category_id': debtOut,
        'wallet_id': kCashWalletId,
        'created_at': 0,
        'updated_at': 0,
      });
      await old.insert('transactions', {
        'type': 'expense',
        'amount_sen': 45000,
        'category_id': debtOut,
        'wallet_id': kCashWalletId,
        'debt_id': debt,
        'occurred_at': 2000,
        'created_at': 0,
        'updated_at': 0,
      });
      await old.insert('bills', {
        'type': 'expense',
        'name': 'Loan',
        'amount_sen': 45000,
        'category_id': debtOut,
        'wallet_id': kCashWalletId,
        'frequency': 'monthly',
        'start_date': 20270110,
        'debt_id': debt,
        'created_at': 0,
        'updated_at': 0,
      });
      final tables = await repo(old).readAll(includeReceipts: true);
      await old.close();
      await databaseFactoryFfiNoIsolate.deleteDatabase(path);

      await repo(target).replaceAll(contents(tables, schema: 7));
      final row = (await target.query('debts')).single;
      expect(row['id'], debt);
      expect(row['balance_sen'], 500000);
      expect(row['frequency'], 'monthly');
      expect(row['extra_allowed'], 1);
      expect(row['is_archived'], 0);
      expect((await target.query('transactions', where: 'debt_id = ?', whereArgs: [debt])), hasLength(1));
      expect((await target.query('bills', where: 'debt_id = ?', whereArgs: [debt])), hasLength(1));
      expect((await target.rawQuery('PRAGMA foreign_key_check')), isEmpty);
    });

    test('a backup from a newer version is refused and nothing changes', () async {
      final before = await repo(source).readAll(includeReceipts: true);
      await expectLater(
        repo(source).replaceAll(contents(before, schema: Migrations.latestVersion + 1)),
        throwsA(isA<BackupTooNew>()),
      );
      expect((await repo(source).readAll(includeReceipts: true))['transactions']!.rows, hasLength(2));
    });

    test('unknown tables or columns, or broken links, are refused and nothing changes', () async {
      final good = await repo(source).readAll(includeReceipts: true);
      Future<void> refused(Map<String, BackupTable> tables) async {
        await expectLater(repo(source).replaceAll(contents(tables)), throwsA(isA<BackupNotRecognised>()));
        expect((await source.query('transactions')), hasLength(2));
      }

      await refused({
        ...good,
        'evil': const BackupTable(columns: ['x'], rows: []),
      });
      await refused({
        ...good,
        'settings': const BackupTable(
          columns: ['key', 'value"); DROP TABLE transactions; --'],
          rows: [
            ['a', 'b'],
          ],
        ),
      });
      // A transaction pointing at a wallet that does not exist.
      final tx = good['transactions']!;
      final walletAt = tx.columns.indexOf('wallet_id');
      await refused({
        ...good,
        'transactions': BackupTable(
          columns: tx.columns,
          rows: [
            for (final r in tx.rows) [...r]..[walletAt] = 999,
          ],
        ),
      });
    });
  });
}
