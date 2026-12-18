import 'dart:io';

import 'package:mybudgetly/core/security/secure_store.dart';
import 'package:mybudgetly/features/receipts/data/receipt_cipher.dart';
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
    late MemorySecureStore store;
    late ReceiptFiles files;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('duitku_files');
      store = MemorySecureStore();
      files = ReceiptFiles(Directory('${dir.path}/receipts'), ReceiptCipher(store));
    });
    tearDown(() => dir.deleteSync(recursive: true));

    bool containsImage(List<int> haystack) {
      // The PNG signature and IHDR chunk must not appear anywhere in an encrypted file.
      final needle = kTinyPng.sublist(0, 16);
      outer:
      for (var i = 0; i + needle.length <= haystack.length; i++) {
        for (var j = 0; j < needle.length; j++) {
          if (haystack[i + j] != needle[j]) continue outer;
        }
        return true;
      }
      return false;
    }

    test('imports an encrypted copy with a unique name, and moves when asked', () async {
      final source = File('${dir.path}/photo.jpg')..writeAsBytesSync(kTinyPng);
      final a = await files.import(source.path);
      final b = await files.import(source.path, move: true);
      expect(a, isNot(b));
      expect(a, endsWith('.jpg'));
      expect(source.existsSync(), isFalse);
      expect(files.names(), unorderedEquals([a, b]));

      final stored = File('${files.root.path}/$a').readAsBytesSync();
      expect(ReceiptCipher.isSealed(stored), isTrue);
      expect(containsImage(stored), isFalse);
      expect(files.sizeOf(a), stored.length);
      expect(await files.read(a), kTinyPng);
      expect(store.values[ReceiptCipher.keyName], isNotNull);
    });

    test('the same image encrypts differently each time, under one key', () async {
      final source = File('${dir.path}/photo.jpg')..writeAsBytesSync(kTinyPng);
      final a = await files.import(source.path);
      final b = await files.import(source.path);
      final bytesA = File('${files.root.path}/$a').readAsBytesSync();
      final bytesB = File('${files.root.path}/$b').readAsBytesSync();
      expect(bytesA, isNot(bytesB));
      expect(store.values, hasLength(1));
    });

    test('a changed file or another key is refused, never shown as garbage', () async {
      final source = File('${dir.path}/photo.jpg')..writeAsBytesSync(kTinyPng);
      final name = await files.import(source.path);
      final path = '${files.root.path}/$name';
      final bytes = File(path).readAsBytesSync();

      final other = ReceiptFiles(files.root, ReceiptCipher(MemorySecureStore()));
      await expectLater(other.read(name), throwsA(isA<Exception>()));

      bytes[bytes.length - 20] ^= 1;
      File(path).writeAsBytesSync(bytes);
      await expectLater(files.read(name), throwsA(isA<Exception>()));
    });

    test('a key that cannot be read is never replaced', () async {
      final broken = _FailingStore();
      final cipher = ReceiptCipher(broken);
      await expectLater(cipher.seal([1, 2, 3]), throwsA(isA<StateError>()));
      expect(broken.writes, 0);
    });

    test('plain images from before encryption stay readable and are encrypted once', () async {
      files.root.createSync(recursive: true);
      File('${files.root.path}/receipt_1_old.jpg').writeAsBytesSync(kTinyPng);
      expect(await files.read('receipt_1_old.jpg'), kTinyPng);
      expect(await files.encryptLegacy(), 1);
      final stored = File('${files.root.path}/receipt_1_old.jpg').readAsBytesSync();
      expect(ReceiptCipher.isSealed(stored), isTrue);
      expect(await files.read('receipt_1_old.jpg'), kTinyPng);
      expect(await files.encryptLegacy(), 0);
      expect(files.names(), ['receipt_1_old.jpg']);
    });

    test('the start-up check reads headers only, and treats short files as plain', () async {
      files.root.createSync(recursive: true);
      // Too short to be encrypted, even though it starts with the magic bytes.
      File('${files.root.path}/receipt_2_tiny.jpg').writeAsBytesSync([0x4D, 0x42, 0x52, 0x43, 1]);
      await files.write('receipt_3_new.jpg', kTinyPng);
      final sealed = File('${files.root.path}/receipt_3_new.jpg').readAsBytesSync();
      expect(
        ReceiptCipher.isSealedHeader(sealed.sublist(0, ReceiptCipher.magicLength), sealed.length),
        isTrue,
      );
      expect(ReceiptCipher.isSealedHeader([0x4D, 0x42, 0x52, 0x43], 5), isFalse);
      expect(await files.encryptLegacy(), 1);
      expect(File('${files.root.path}/receipt_3_new.jpg').readAsBytesSync(), sealed); // Untouched.
      expect(await files.read('receipt_2_tiny.jpg'), [0x4D, 0x42, 0x52, 0x43, 1]);
    });

    test('scan copies are plain, separate and removed', () async {
      final source = File('${dir.path}/photo.png')..writeAsBytesSync(kTinyPng);
      final name = await files.import(source.path);
      final copy = await files.decryptToScratch(name);
      expect(copy.readAsBytesSync(), kTinyPng);
      expect(files.names(), [name]);
      files.deleteScratch(copy);
      expect(copy.existsSync(), isFalse);
      // A copy left by a crash goes at the next sweep.
      final left = await files.decryptToScratch(name);
      files.sweep({name});
      expect(left.existsSync(), isFalse);
      expect(files.exists(name), isTrue);
    });

    test('sweep removes files no receipt refers to; clear removes everything', () async {
      final source = File('${dir.path}/photo.png')..writeAsBytesSync(kTinyPng);
      final keep = await files.import(source.path);
      final orphan = await files.import(source.path);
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

class _FailingStore implements SecureStore {
  int writes = 0;

  @override
  Future<String?> read(String key) async => throw StateError('Keystore unavailable');

  @override
  Future<void> write(String key, String value) async => writes++;

  @override
  Future<void> delete(String key) async {}
}
