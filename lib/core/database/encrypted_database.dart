import 'dart:io';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../security/secure_store.dart';

/// What is on disk at the database path.
enum DatabaseFileState { missing, plaintext, encrypted }

/// The database key could not be read, so an encrypted database cannot be
/// opened. Happens if Android's Keystore loses the key (for example after a
/// factory reset of the lock screen on some phones).
class DatabaseKeyUnavailable implements Exception {
  const DatabaseKeyUnavailable(this.cause);

  final Object? cause;

  @override
  String toString() => 'DatabaseKeyUnavailable';
}

/// Opens and converts SQLCipher databases. The device implementation uses
/// sqflite_sqlcipher; tests use a fake.
abstract class CipherEngine {
  /// Opens [path] with the raw [key] (or unencrypted when [key] is null) and
  /// runs the usual configure, create and upgrade callbacks.
  Future<Database> open(String path, {required String? key});

  /// Writes an encrypted copy of the plaintext database at [plainPath] to
  /// [encryptedPath], including its schema version.
  Future<void> encryptCopy(String plainPath, String encryptedPath, {required String key});
}

/// The result of [EncryptedDatabase.open].
class OpenedDatabase {
  const OpenedDatabase(this.database, {required this.encrypted});

  final Database database;

  /// False only when the phone's Keystore could not store a key, so the
  /// database had to stay unencrypted.
  final bool encrypted;
}

/// Opens the app database encrypted with a random 256-bit key kept in the
/// [SecureStore] (the Android Keystore), converting an older unencrypted
/// database on the first start after the update.
class EncryptedDatabase {
  EncryptedDatabase({required this.store, required this.engine, Random? random})
    : _random = random ?? Random.secure();

  final SecureStore store;
  final CipherEngine engine;
  final Random _random;

  static const keyName = 'db_key_v1';

  /// SQLite's plaintext file header. An encrypted file starts with random
  /// bytes instead.
  static const _sqliteHeader = 'SQLite format 3\u0000';

  static DatabaseFileState inspect(String path) {
    final file = File(path);
    if (!file.existsSync() || file.lengthSync() == 0) return DatabaseFileState.missing;
    final raf = file.openSync();
    try {
      final head = raf.readSync(16);
      return String.fromCharCodes(head) == _sqliteHeader
          ? DatabaseFileState.plaintext
          : DatabaseFileState.encrypted;
    } finally {
      raf.closeSync();
    }
  }

  /// SQLCipher's raw key syntax: the hex key is used directly, without a
  /// password-based key derivation, because it is already random.
  static String rawKey(String hex) => "x'$hex'";

  Future<OpenedDatabase> open(String path) async {
    _recoverInterruptedConversion(path);
    final state = inspect(path);

    String? key;
    try {
      key = await store.read(keyName);
      if (key == null && state != DatabaseFileState.encrypted) {
        final created = _newKey();
        await store.write(keyName, created);
        // Only use a key that can be read back; otherwise the data would be
        // locked away on the next start.
        key = await store.read(keyName) == created ? created : null;
      }
    } catch (e) {
      if (state == DatabaseFileState.encrypted) throw DatabaseKeyUnavailable(e);
      key = null;
    }

    if (state == DatabaseFileState.encrypted) {
      if (key == null) throw const DatabaseKeyUnavailable(null);
      return OpenedDatabase(await engine.open(path, key: rawKey(key)), encrypted: true);
    }
    if (key == null) {
      return OpenedDatabase(await engine.open(path, key: null), encrypted: false);
    }
    if (state == DatabaseFileState.plaintext) {
      await _convert(path, key);
    }
    return OpenedDatabase(await engine.open(path, key: rawKey(key)), encrypted: true);
  }

  String _newKey() {
    final buffer = StringBuffer();
    for (var i = 0; i < 32; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static String _converting(String path) => '$path.encrypting';
  static String _old(String path) => '$path.plain';

  /// Converts the plaintext database at [path] in place. The new file is
  /// written next to it and swapped in by renaming, so an interruption leaves
  /// either the old or the new database, never a half-written one.
  Future<void> _convert(String path, String key) async {
    _deleteWithJournals(_converting(path));
    await engine.encryptCopy(path, _converting(path), key: rawKey(key));
    if (inspect(_converting(path)) != DatabaseFileState.encrypted) {
      _deleteWithJournals(_converting(path));
      throw StateError('Encrypted copy was not written');
    }
    File(path).renameSync(_old(path));
    File(_converting(path)).renameSync(path);
    _deleteWithJournals(_old(path));
    for (final suffix in const ['-journal', '-wal', '-shm']) {
      final f = File('$path$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }

  /// Finishes or undoes a conversion that was cut off (the app was killed or
  /// the phone switched off between the two renames).
  static void _recoverInterruptedConversion(String path) {
    final current = File(path);
    final old = File(_old(path));
    final converting = File(_converting(path));
    if (!current.existsSync() && old.existsSync()) {
      if (converting.existsSync() && inspect(converting.path) == DatabaseFileState.encrypted) {
        converting.renameSync(path);
      } else {
        old.renameSync(path);
      }
    }
    if (current.existsSync() || File(path).existsSync()) {
      if (old.existsSync() && inspect(path) == DatabaseFileState.encrypted) _deleteWithJournals(old.path);
      _deleteWithJournals(converting.path);
    }
  }

  static void _deleteWithJournals(String path) {
    for (final suffix in const ['', '-journal', '-wal', '-shm']) {
      final f = File('$path$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }
}
