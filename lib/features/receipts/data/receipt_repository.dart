import 'package:sqflite/sqflite.dart';

import '../domain/receipt.dart';

/// All SQL for receipts. Image files are handled by `ReceiptFiles`.
class ReceiptRepository {
  ReceiptRepository(this._db);

  final Database _db;

  Future<List<Receipt>> forTransaction(int transactionId) async {
    final rows = await _db.query(
      'receipts',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'id',
    );
    return rows.map(Receipt.fromRow).toList();
  }

  /// Adds [add] (file name and size) to a transaction and removes the
  /// receipts with ids in [remove], in one database transaction. Returns the
  /// file names of the removed receipts so their images can be deleted.
  Future<List<String>> change(
    int transactionId, {
    List<(String, int)> add = const [],
    Set<int> remove = const {},
  }) {
    return _db.transaction((txn) async {
      final removed = <String>[];
      for (final id in remove) {
        final rows = await txn.query(
          'receipts',
          columns: ['file_name'],
          where: 'id = ? AND transaction_id = ?',
          whereArgs: [id, transactionId],
        );
        if (rows.isEmpty) continue;
        await txn.delete('receipts', where: 'id = ?', whereArgs: [id]);
        removed.add(rows.single['file_name']! as String);
      }
      final count =
          Sqflite.firstIntValue(
            await txn.rawQuery('SELECT COUNT(*) FROM receipts WHERE transaction_id = ?', [transactionId]),
          ) ??
          0;
      if (count + add.length > kMaxReceiptsPerTransaction) {
        throw ArgumentError('At most $kMaxReceiptsPerTransaction receipts per transaction');
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final (name, size) in add) {
        await txn.insert('receipts', {
          'transaction_id': transactionId,
          'file_name': name,
          'size_bytes': size,
          'created_at': now,
        });
      }
      return removed;
    });
  }

  Future<List<String>> fileNamesFor(int transactionId) async =>
      (await forTransaction(transactionId)).map((r) => r.fileName).toList();

  Future<Set<String>> allFileNames() async {
    final rows = await _db.query('receipts', columns: ['file_name']);
    return {for (final r in rows) r['file_name']! as String};
  }

  Future<ReceiptUsage> usage() async {
    final rows = await _db.rawQuery('''
      SELECT COUNT(*) AS n, COALESCE(SUM(r.size_bytes), 0) AS bytes, MIN(t.occurred_at) AS oldest
      FROM receipts r JOIN transactions t ON t.id = r.transaction_id''');
    final r = rows.single;
    final oldest = r['oldest'] as int?;
    return ReceiptUsage(
      count: r['n']! as int,
      totalBytes: r['bytes']! as int,
      oldest: oldest == null ? null : DateTime.fromMillisecondsSinceEpoch(oldest),
    );
  }

  /// Removes receipts of transactions dated before [cutoff] (the
  /// transactions stay). Returns the file names to delete.
  Future<List<String>> deleteOlderThan(DateTime cutoff) {
    return _db.transaction((txn) async {
      const where = 'transaction_id IN (SELECT id FROM transactions WHERE occurred_at < ?)';
      final args = [cutoff.millisecondsSinceEpoch];
      final rows = await txn.query('receipts', columns: ['file_name'], where: where, whereArgs: args);
      await txn.delete('receipts', where: where, whereArgs: args);
      return [for (final r in rows) r['file_name']! as String];
    });
  }

  /// Removes every receipt (the transactions stay). Returns the file names.
  Future<List<String>> deleteAll() {
    return _db.transaction((txn) async {
      final rows = await txn.query('receipts', columns: ['file_name']);
      await txn.delete('receipts');
      return [for (final r in rows) r['file_name']! as String];
    });
  }
}
