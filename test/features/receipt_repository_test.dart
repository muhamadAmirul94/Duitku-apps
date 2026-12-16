import 'dart:io';

import 'package:mybudgetly/features/receipts/data/receipt_files.dart';
import 'package:mybudgetly/features/receipts/data/receipt_repository.dart';
import 'package:mybudgetly/features/receipts/domain/receipt.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late ReceiptRepository repo;
  late TransactionRepository txs;
  late int food;

  setUp(() async {
    db = await openTestDatabase();
    repo = ReceiptRepository(db);
    txs = TransactionRepository(db);
    food = (await db.query('categories', where: "system_key = 'food'")).single['id']! as int;
  });
  tearDown(() => db.close());

  Future<int> tx(DateTime at) => txs.insert(
    TransactionDraft(
      type: TransactionType.expense,
      amountSen: 1000,
      categoryId: food,
      walletId: kCashWalletId,
      occurredAt: at,
    ),
  );

  test('adds and removes receipts in one step, returning removed file names', () async {
    final id = await tx(DateTime(2026, 12, 1));
    await repo.change(id, add: [('a.jpg', 100), ('b.jpg', 250)]);
    final saved = await repo.forTransaction(id);
    expect(saved.map((r) => r.fileName), ['a.jpg', 'b.jpg']);
    expect((await txs.byId(id))!.receiptCount, 2);

    final removed = await repo.change(id, add: [('c.jpg', 50)], remove: {saved.first.id});
    expect(removed, ['a.jpg']);
    expect((await repo.forTransaction(id)).map((r) => r.fileName), ['b.jpg', 'c.jpg']);
    // An id from another transaction is ignored.
    final other = await tx(DateTime(2026, 12, 2));
    expect(await repo.change(other, remove: {saved.last.id}), isEmpty);
  });

  test('at most five receipts per transaction', () async {
    final id = await tx(DateTime(2026, 12, 1));
    await repo.change(id, add: [for (var i = 0; i < kMaxReceiptsPerTransaction; i++) ('r$i.jpg', 1)]);
    expect(() => repo.change(id, add: [('extra.jpg', 1)]), throwsArgumentError);
    expect(await repo.forTransaction(id), hasLength(kMaxReceiptsPerTransaction));
  });

  test('usage, deleting older receipts and deleting all keep the transactions', () async {
    final old = await tx(DateTime(2025, 1, 10));
    final recent = await tx(DateTime(2026, 12, 1));
    expect((await repo.usage()).count, 0);
    await repo.change(old, add: [('old.jpg', 1000)]);
    await repo.change(recent, add: [('new1.jpg', 2000), ('new2.jpg', 3000)]);

    final usage = await repo.usage();
    expect(usage.count, 3);
    expect(usage.totalBytes, 6000);
    expect(usage.oldest, DateTime(2025, 1, 10));

    expect(await repo.deleteOlderThan(DateTime(2026, 1, 1)), ['old.jpg']);
    expect(await repo.allFileNames(), {'new1.jpg', 'new2.jpg'});
    expect(await repo.deleteAll(), unorderedEquals(['new1.jpg', 'new2.jpg']));
    expect((await repo.usage()).count, 0);
    expect(await db.query('transactions'), hasLength(2));
  });

  test('deleting a transaction removes its receipt rows', () async {
    final id = await tx(DateTime(2026, 12, 1));
    await repo.change(id, add: [('a.jpg', 1)]);
    await txs.delete(id);
    expect(await repo.allFileNames(), isEmpty);
  });

  group('ReceiptFiles', () {
    late Directory dir;
    late ReceiptFiles files;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('duitku_files');
      files = ReceiptFiles(Directory('${dir.path}/receipts'));
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('imports a copy with a unique name, and moves when asked', () {
      final source = File('${dir.path}/photo.jpg')..writeAsBytesSync(kTinyPng);
      final a = files.import(source.path);
      final b = files.import(source.path, move: true);
      expect(a, isNot(b));
      expect(a, endsWith('.jpg'));
      expect(source.existsSync(), isFalse);
      expect(files.sizeOf(a), kTinyPng.length);
      expect(files.names(), unorderedEquals([a, b]));
    });

    test('sweep removes files no receipt refers to; clear removes everything', () {
      final source = File('${dir.path}/photo.png')..writeAsBytesSync(kTinyPng);
      final keep = files.import(source.path);
      final orphan = files.import(source.path);
      expect(keep, endsWith('.png'));
      expect(files.sweep({keep}), 1);
      expect(files.exists(keep), isTrue);
      expect(files.exists(orphan), isFalse);
      files.delete('missing.jpg');
      expect(files.sizeOf('missing.jpg'), 0);
      files.clear();
      expect(files.names(), isEmpty);
    });
  });

  test('sizes read naturally', () {
    expect(formatBytes(900), '900 B');
    expect(formatBytes(350 * 1024), '350 KB');
    expect(formatBytes(1288490), '1.2 MB');
  });
}
