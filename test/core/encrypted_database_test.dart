import 'dart:io';
import 'dart:math';

import 'package:mybudgetly/core/database/app_database.dart';
import 'package:mybudgetly/core/database/encrypted_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

/// Stands in for SQLCipher: "encrypting" writes random bytes, so the file no
/// longer has SQLite's header, and opening returns an in-memory database.
class FakeCipherEngine implements CipherEngine {
  final opened = <String?>[];
  final copies = <(String, String, String)>[];
  bool failCopy = false;

  @override
  Future<Database> open(String path, {required String? key}) async {
    opened.add(key);
    return databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
  }

  @override
  Future<void> encryptCopy(String plainPath, String encryptedPath, {required String key}) async {
    copies.add((plainPath, encryptedPath, key));
    if (failCopy) throw StateError('disk full');
    final rnd = Random(1);
    File(encryptedPath).writeAsBytesSync(List.generate(4096, (_) => rnd.nextInt(256)));
  }
}

/// A secure store that cannot be written to (a broken Keystore).
class BrokenSecureStore extends MemorySecureStore {
  @override
  Future<void> write(String key, String value) async => throw StateError('keystore');
}

void main() {
  late Directory dir;
  late String path;
  late MemorySecureStore store;
  late FakeCipherEngine engine;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('duitku_enc');
    path = '${dir.path}/duitku.db';
    store = MemorySecureStore();
    engine = FakeCipherEngine();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> makePlaintextDb() async {
    sqfliteFfiInit();
    final db = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    await db.close();
  }

  EncryptedDatabase subject([MemorySecureStore? s]) => EncryptedDatabase(store: s ?? store, engine: engine);

  test('inspect tells missing, plaintext and encrypted files apart', () async {
    expect(EncryptedDatabase.inspect(path), DatabaseFileState.missing);
    await makePlaintextDb();
    expect(EncryptedDatabase.inspect(path), DatabaseFileState.plaintext);
    File(path).writeAsBytesSync(List.filled(64, 7));
    expect(EncryptedDatabase.inspect(path), DatabaseFileState.encrypted);
  });

  test('a new install gets a random 256-bit key, used as a raw SQLCipher key', () async {
    final opened = await subject().open(path);
    await opened.database.close();
    final key = store.values[EncryptedDatabase.keyName]!;
    expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(opened.encrypted, isTrue);
    expect(engine.copies, isEmpty);
    expect(engine.opened, ["x'$key'"]);

    // A second install would get a different key.
    final other = MemorySecureStore();
    await (await subject(other).open('${dir.path}/other.db')).database.close();
    expect(other.values[EncryptedDatabase.keyName], isNot(key));
  });

  test('an existing plaintext database is converted and swapped in', () async {
    await makePlaintextDb();
    final opened = await subject().open(path);
    await opened.database.close();
    final key = store.values[EncryptedDatabase.keyName]!;
    expect(engine.copies.single, (path, '$path.encrypting', "x'$key'"));
    expect(EncryptedDatabase.inspect(path), DatabaseFileState.encrypted);
    expect(File('$path.encrypting').existsSync(), isFalse);
    expect(File('$path.plain').existsSync(), isFalse);
    expect(opened.encrypted, isTrue);

    // Next start: already encrypted, opened with the same key, no conversion.
    engine.copies.clear();
    await (await subject().open(path)).database.close();
    expect(engine.copies, isEmpty);
    expect(engine.opened.last, "x'$key'");
  });

  test('a failed conversion keeps the plaintext database untouched', () async {
    await makePlaintextDb();
    final before = File(path).readAsBytesSync();
    engine.failCopy = true;
    await expectLater(subject().open(path), throwsStateError);
    expect(File(path).readAsBytesSync(), before);
    expect(File('$path.encrypting').existsSync(), isFalse);
  });

  test('an encrypted database without its key reports the key as lost', () async {
    File(path).writeAsBytesSync(List.filled(4096, 9));
    await expectLater(subject().open(path), throwsA(isA<DatabaseKeyUnavailable>()));
    // The unreadable file is never replaced by a new database.
    expect(File(path).readAsBytesSync().first, 9);
    expect(store.values, isEmpty);
  });

  test('a broken Keystore keeps a plaintext database working, unencrypted', () async {
    await makePlaintextDb();
    final opened = await subject(BrokenSecureStore()).open(path);
    await opened.database.close();
    expect(opened.encrypted, isFalse);
    expect(engine.opened, [null]);
    expect(EncryptedDatabase.inspect(path), DatabaseFileState.plaintext);
  });

  group('recovers from a conversion cut off between the two renames', () {
    test('finishes it when the encrypted copy is complete', () async {
      store.values[EncryptedDatabase.keyName] = 'ab' * 32;
      await makePlaintextDb();
      File(path).renameSync('$path.plain');
      File('$path.encrypting').writeAsBytesSync(List.filled(4096, 3));
      final opened = await subject().open(path);
      await opened.database.close();
      expect(EncryptedDatabase.inspect(path), DatabaseFileState.encrypted);
      expect(File('$path.plain').existsSync(), isFalse);
      expect(engine.copies, isEmpty);
    });

    test('rolls back when it is not', () async {
      store.values[EncryptedDatabase.keyName] = 'ab' * 32;
      await makePlaintextDb();
      File(path).renameSync('$path.plain');
      final opened = await subject().open(path);
      await opened.database.close();
      // The plaintext file came back and was then converted normally.
      expect(engine.copies, hasLength(1));
      expect(EncryptedDatabase.inspect(path), DatabaseFileState.encrypted);
      expect(File('$path.plain').existsSync(), isFalse);
    });
  });
}
