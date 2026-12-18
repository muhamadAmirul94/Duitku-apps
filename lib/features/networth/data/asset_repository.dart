import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../domain/asset.dart';

/// All SQL for assets and liabilities the user values by hand.
class AssetRepository {
  AssetRepository(this._db);

  final Database _db;

  Future<List<AssetStatus>> statuses() async {
    final assets = await _db.query('assets', orderBy: 'id');
    final records = await _db.query('asset_values', orderBy: 'recorded_on DESC, id DESC');
    final byAsset = <int, List<ValueRecord>>{};
    for (final r in records) {
      (byAsset[r['asset_id']! as int] ??= []).add(ValueRecord.fromRow(r));
    }
    return [
      for (final a in assets)
        AssetStatus(asset: Asset.fromRow(a), records: byAsset[a['id']! as int] ?? const []),
    ];
  }

  Future<AssetStatus?> statusById(int id) async {
    final assets = await _db.query('assets', where: 'id = ?', whereArgs: [id]);
    if (assets.isEmpty) return null;
    final records = await _db.query(
      'asset_values',
      where: 'asset_id = ?',
      whereArgs: [id],
      orderBy: 'recorded_on DESC, id DESC',
    );
    return AssetStatus(
      asset: Asset.fromRow(assets.first),
      records: records.map(ValueRecord.fromRow).toList(),
    );
  }

  /// Creates an asset or liability with its first value.
  Future<int> create(
    AssetKind kind, {
    required String name,
    String? note,
    required int valueSen,
    required int recordedOn,
  }) {
    final columns = _columns(kind, name, note);
    _checkValue(valueSen, recordedOn);
    return _db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final id = await txn.insert('assets', {...columns, 'created_at': now, 'updated_at': now});
      await txn.insert('asset_values', {
        'asset_id': id,
        'value_sen': valueSen,
        'recorded_on': recordedOn,
        'created_at': now,
      });
      return id;
    });
  }

  /// Changes the kind, name and note. An asset stays an asset and a liability a liability.
  Future<void> update(int id, AssetKind kind, {required String name, String? note}) async {
    final current = await statusById(id);
    if (current == null) throw StateError('Asset $id not found');
    if (current.asset.isLiability != kind.isLiability) throw ArgumentError.value(kind, 'kind');
    await _db.update(
      'assets',
      {..._columns(kind, name, note), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Sold or closed: the value is 0 from [on] (`yyyymmdd`) and the asset leaves the lists. Its
  /// history stays, so past net worth does not change.
  Future<void> close(int id, {required int on}) => _db.transaction((txn) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await txn.rawInsert(
      '''
      INSERT INTO asset_values (asset_id, value_sen, recorded_on, created_at) VALUES (?, 0, ?, ?)
      ON CONFLICT (asset_id, recorded_on) DO UPDATE SET value_sen = 0''',
      [id, on, now],
    );
    await txn.update('assets', {'is_archived': 1, 'updated_at': now}, where: 'id = ?', whereArgs: [id]);
  });

  /// Tracks a closed asset again; its value stays 0 until the user records a new one.
  Future<void> reopen(int id) => _db.update(
    'assets',
    {'is_archived': 0, 'updated_at': DateTime.now().millisecondsSinceEpoch},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Records the value on [recordedOn], replacing one already recorded that day.
  Future<void> recordValue(int assetId, {required int valueSen, required int recordedOn}) async {
    _checkValue(valueSen, recordedOn);
    await _db.rawInsert(
      '''
      INSERT INTO asset_values (asset_id, value_sen, recorded_on, created_at) VALUES (?, ?, ?, ?)
      ON CONFLICT (asset_id, recorded_on) DO UPDATE SET value_sen = excluded.value_sen''',
      [assetId, valueSen, recordedOn, DateTime.now().millisecondsSinceEpoch],
    );
  }

  /// Deletes a recorded value. An asset keeps at least one.
  Future<void> deleteRecord(int recordId) {
    return _db.transaction((txn) async {
      final rows = await txn.rawQuery(
        'SELECT (SELECT COUNT(*) FROM asset_values v WHERE v.asset_id = s.asset_id) AS n '
        'FROM asset_values s WHERE s.id = ?',
        [recordId],
      );
      if (rows.isEmpty) return;
      if ((rows.first['n']! as int) < 2) throw StateError('An asset keeps at least one value');
      await txn.delete('asset_values', where: 'id = ?', whereArgs: [recordId]);
    });
  }

  /// Deletes the asset and its history.
  Future<void> delete(int id) => _db.delete('assets', where: 'id = ?', whereArgs: [id]);

  static Map<String, Object?> _columns(AssetKind kind, String rawName, String? rawNote) {
    final name = rawName.trim();
    if (name.isEmpty || name.length > Asset.maxNameLength) {
      throw ArgumentError.value(rawName, 'name', 'must be 1-${Asset.maxNameLength} characters');
    }
    final note = rawNote?.trim();
    final cleanedNote = (note == null || note.isEmpty) ? null : note;
    if (cleanedNote != null && cleanedNote.length > Asset.maxNoteLength) {
      throw ArgumentError.value(rawNote, 'note', 'must be at most ${Asset.maxNoteLength} characters');
    }
    return {'kind': kind.dbValue, 'name': name, 'note': cleanedNote};
  }

  static void _checkValue(int sen, int recordedOn) {
    if (sen < 0 || sen > Money.maxSen) {
      throw ArgumentError.value(sen, 'valueSen', 'must be between 0 and ${Money.maxSen}');
    }
    if (recordedOn < 19000101 || recordedOn > 99991231) throw ArgumentError.value(recordedOn, 'recordedOn');
  }
}
