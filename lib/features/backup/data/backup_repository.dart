import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../../../core/database/migrations.dart';
import '../domain/backup_codec.dart';

/// Reads every table for a backup, and replaces every table from one.
class BackupRepository {
  BackupRepository(this._db, {required DatabaseFactory scratchFactory})
    : _scratchFactory = scratchFactory; // ignore: prefer_initializing_formals

  final Database _db;

  /// Opens the in-memory database a restore is prepared in. Nothing is
  /// written to disk there.
  final DatabaseFactory _scratchFactory;

  static Future<List<String>> _tableNames(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%' AND name <> 'android_metadata' ORDER BY name",
    );
    return [for (final r in rows) r['name']! as String];
  }

  static Future<List<String>> _columns(DatabaseExecutor db, String table) async {
    final rows = await db.rawQuery('PRAGMA table_info("$table")');
    return [for (final r in rows) r['name']! as String];
  }

  static Future<Map<String, BackupTable>> _read(DatabaseExecutor db, {Set<String> skip = const {}}) async {
    final tables = <String, BackupTable>{};
    for (final name in await _tableNames(db)) {
      final columns = await _columns(db, name);
      final rows = skip.contains(name) ? const <Map<String, Object?>>[] : await db.query(name);
      tables[name] = BackupTable(
        columns: columns,
        rows: [
          for (final r in rows)
            [
              for (final c in columns)
                if (r[c] is Uint8List) throw StateError('BLOB columns are not supported') else r[c],
            ],
        ],
      );
    }
    return tables;
  }

  /// Every row of every table. Without receipts the `receipts` table is left
  /// empty, so a restore never points at photos it does not have.
  Future<Map<String, BackupTable>> readAll({required bool includeReceipts}) =>
      _read(_db, skip: includeReceipts ? const {} : const {'receipts'});

  /// Replaces every row in the database with the backup's, in one
  /// transaction: either all of it is restored or nothing changes.
  ///
  /// The backup is first loaded into an in-memory database at its own schema
  /// version and upgraded with the normal migrations, so backups from older
  /// versions of MyBudgetly restore correctly.
  Future<void> replaceAll(BackupContents backup) async {
    if (backup.schemaVersion > Migrations.latestVersion) throw const BackupTooNew();
    if (backup.schemaVersion < 1) throw const BackupNotRecognised();

    final scratch = await _scratchFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: backup.schemaVersion,
        singleInstance: false,
        onCreate: (db, version) => Migrations.run(db, from: 0, to: version),
      ),
    );
    try {
      // Load the rows exactly as they were; foreign keys are checked after.
      await scratch.execute('PRAGMA foreign_keys = OFF');
      final known = await _tableNames(scratch);
      // Only names this version knows reach the SQL below.
      for (final e in backup.tables.entries) {
        if (!known.contains(e.key)) throw const BackupNotRecognised();
        final columns = await _columns(scratch, e.key);
        if (!e.value.columns.every(columns.contains)) throw const BackupNotRecognised();
      }
      await scratch.transaction((txn) async {
        for (final name in known) {
          await txn.delete(name);
        }
        await _insert(txn, backup.tables);
      });
      await scratch.execute('PRAGMA foreign_keys = ON');
      if ((await scratch.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) throw const BackupNotRecognised();
      if (backup.schemaVersion < Migrations.latestVersion) {
        await Migrations.run(scratch, from: backup.schemaVersion, to: Migrations.latestVersion);
      }
      final upgraded = await _read(scratch);

      await _db.transaction((txn) async {
        // Checked at commit, so rows can be removed and added in any order.
        await txn.execute('PRAGMA defer_foreign_keys = ON');
        for (final name in await _tableNames(txn)) {
          await txn.delete(name);
        }
        await _insert(txn, upgraded);
      });
    } finally {
      await scratch.close();
    }
  }

  static Future<void> _insert(DatabaseExecutor db, Map<String, BackupTable> tables) async {
    for (final e in tables.entries) {
      final columns = e.value.columns;
      if (columns.isEmpty || e.value.rows.isEmpty) continue;
      final sql =
          'INSERT INTO "${e.key}" (${columns.map((c) => '"$c"').join(', ')}) '
          'VALUES (${List.filled(columns.length, '?').join(', ')})';
      final batch = db.batch();
      for (final row in e.value.rows) {
        if (row.length != columns.length) throw const BackupNotRecognised();
        batch.rawInsert(sql, row);
      }
      await batch.commit(noResult: true);
    }
  }
}
