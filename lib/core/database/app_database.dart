import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'migrations.dart';

/// Opens and configures the single on-device SQLite database.
///
/// DuitKu is offline-first: every record lives in this file on the device.
/// Nothing is sent to a server.
abstract final class AppDatabase {
  static const String fileName = 'duitku.db';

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
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => Migrations.run(db, from: 0, to: version),
        onUpgrade: (db, from, to) => Migrations.run(db, from: from, to: to),
      ),
    );
  }
}
