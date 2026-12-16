import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as cipher;

import '../security/secure_store.dart';
import 'encrypted_database.dart';
import 'migrations.dart';

/// Opens and configures the single on-device SQLite database.
///
/// MyBudgetly is offline-first: every record lives in this file on the device.
/// Nothing is sent to a server.
abstract final class AppDatabase {
  static const String fileName = 'mybudgetly.db';

  /// Opens the encrypted on-device database (SQLCipher, AES-256), converting
  /// an older unencrypted database the first time.
  static Future<OpenedDatabase> openEncrypted({SecureStore store = const DeviceSecureStore()}) async {
    final path = p.join(await cipher.getDatabasesPath(), fileName);
    return EncryptedDatabase(store: store, engine: const SqlCipherEngine()).open(path);
  }

  static Future<void> _configure(Database db) => db.execute('PRAGMA foreign_keys = ON');

  /// Opens the database at the default location for the platform.
  static Future<Database> open({DatabaseFactory? factory}) async {
    final dbFactory = factory ?? databaseFactory;
    final path = p.join(await dbFactory.getDatabasesPath(), fileName);
    return openAt(path, factory: dbFactory);
  }

  /// Opens the database at [path] (use [inMemoryDatabasePath] in tests).
  ///
  /// [version] defaults to the latest schema; tests pass an older version to
  /// exercise upgrades.
  static Future<Database> openAt(String path, {DatabaseFactory? factory, int? version}) {
    final dbFactory = factory ?? databaseFactory;
    return dbFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version ?? Migrations.latestVersion,
        onConfigure: _configure,
        onCreate: (db, version) => Migrations.run(db, from: 0, to: version),
        onUpgrade: (db, from, to) => Migrations.run(db, from: from, to: to),
      ),
    );
  }
}

/// SQLCipher through sqflite_sqlcipher (Android and iOS).
class SqlCipherEngine implements CipherEngine {
  const SqlCipherEngine();

  @override
  Future<Database> open(String path, {required String? key}) => cipher.openDatabase(
    path,
    password: key,
    version: Migrations.latestVersion,
    onConfigure: AppDatabase._configure,
    onCreate: (db, version) => Migrations.run(db, from: 0, to: version),
    onUpgrade: (db, from, to) => Migrations.run(db, from: from, to: to),
  );

  @override
  Future<void> encryptCopy(String plainPath, String encryptedPath, {required String key}) async {
    // An empty key opens a plaintext database. sqlcipher_export copies the
    // schema and every row into the attached, encrypted file.
    final db = await cipher.openDatabase(plainPath, password: '', singleInstance: false);
    try {
      final version = (await db.rawQuery('PRAGMA user_version')).first.values.first as int;
      await db.execute("ATTACH DATABASE '${_quote(encryptedPath)}' AS encrypted KEY \"$key\"");
      await db.rawQuery("SELECT sqlcipher_export('encrypted')");
      await db.execute('PRAGMA encrypted.user_version = $version');
      await db.execute('DETACH DATABASE encrypted');
    } finally {
      await db.close();
    }
  }

  static String _quote(String s) => s.replaceAll("'", "''");
}
