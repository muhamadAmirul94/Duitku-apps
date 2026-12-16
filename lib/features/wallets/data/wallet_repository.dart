import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../domain/wallet.dart';

/// Thrown when a wallet cannot be deleted because transactions or
/// transfers use it.
class WalletInUseException implements Exception {
  const WalletInUseException(this.recordCount);

  final int recordCount;

  @override
  String toString() => 'WalletInUseException($recordCount records)';
}

/// Thrown when archiving or deleting would leave no active wallet to record
/// transactions in.
class LastWalletException implements Exception {
  const LastWalletException();

  @override
  String toString() => 'LastWalletException';
}

/// All SQL for wallets and their balances.
class WalletRepository {
  WalletRepository(this._db);

  final Database _db;

  /// Balance = opening balance + income - expenses + transfers in - transfers
  /// out, all summed by SQLite on INTEGER sen columns.
  static const _balanceSelect = '''
    SELECT w.*,
      w.opening_balance_sen
      + COALESCE((SELECT SUM(CASE WHEN t.type = 'income' THEN t.amount_sen ELSE -t.amount_sen END)
                  FROM transactions t WHERE t.wallet_id = w.id), 0)
      + COALESCE((SELECT SUM(x.amount_sen) FROM transfers x WHERE x.to_wallet_id = w.id), 0)
      - COALESCE((SELECT SUM(x.amount_sen) FROM transfers x WHERE x.from_wallet_id = w.id), 0)
      AS balance
    FROM wallets w''';

  /// Active wallets in display order.
  Future<List<Wallet>> active() => _query(archived: false);

  Future<List<Wallet>> archived() => _query(archived: true);

  Future<Wallet?> byId(int id) async {
    final rows = await _db.query('wallets', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Wallet.fromRow(rows.first);
  }

  Future<List<Wallet>> _query({required bool archived}) async {
    final rows = await _db.query(
      'wallets',
      where: 'is_archived = ?',
      whereArgs: [archived ? 1 : 0],
      orderBy: 'sort_order, id',
    );
    return rows.map(Wallet.fromRow).toList();
  }

  /// Every wallet with its balance: active ones first, in display order.
  Future<List<WalletBalance>> balances() async {
    final rows = await _db.rawQuery('$_balanceSelect ORDER BY w.is_archived, w.sort_order, w.id');
    return [for (final r in rows) WalletBalance(wallet: Wallet.fromRow(r), balanceSen: r['balance'] as int)];
  }

  /// Sum of every wallet's balance, archived wallets included. Transfers
  /// cancel out, so this is opening balances + income - expenses.
  Future<int> totalBalance() async {
    final rows = await _db.rawQuery('''
      SELECT
        (SELECT COALESCE(SUM(opening_balance_sen), 0) FROM wallets)
        + (SELECT COALESCE(SUM(CASE WHEN type = 'income' THEN amount_sen ELSE -amount_sen END), 0)
           FROM transactions) AS total''');
    return rows.first['total'] as int;
  }

  /// Creates a wallet at the end of the list.
  Future<int> create(WalletDraft draft) async {
    final name = _validName(draft.name ?? '');
    _validOpening(draft.openingBalanceSen);
    return _db.transaction((txn) async {
      final rows = await txn.rawQuery('SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM wallets');
      final now = DateTime.now().millisecondsSinceEpoch;
      return txn.insert('wallets', {
        'kind': draft.kind.dbValue,
        'name': name,
        'color': draft.colorValue,
        'opening_balance_sen': draft.openingBalanceSen,
        'sort_order': rows.first['next'] as int,
        'created_at': now,
        'updated_at': now,
      });
    });
  }

  /// Updates a wallet. For the built-in Cash wallet a null name keeps the
  /// translated name.
  Future<void> update(int id, WalletDraft draft) async {
    final wallet = await byId(id);
    if (wallet == null) throw StateError('Wallet $id not found');
    if (draft.name == null && !wallet.isSystem) throw ArgumentError('Wallets need a name');
    _validOpening(draft.openingBalanceSen);
    await _db.update(
      'wallets',
      {
        'kind': draft.kind.dbValue,
        'name': draft.name == null ? null : _validName(draft.name!),
        'color': draft.colorValue,
        'opening_balance_sen': draft.openingBalanceSen,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Restores the translated name of the built-in Cash wallet.
  Future<void> resetName(int id) =>
      _db.update('wallets', {'name': null}, where: 'id = ? AND system_key IS NOT NULL', whereArgs: [id]);

  /// Saves a new order. [orderedIds] lists the wallets in their new order.
  Future<void> reorder(List<int> orderedIds) async {
    final batch = _db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update('wallets', {'sort_order': i}, where: 'id = ?', whereArgs: [orderedIds[i]]);
    }
    await batch.commit(noResult: true);
  }

  /// Archived wallets are hidden when recording but keep their history and
  /// still count towards the total balance.
  Future<void> setArchived(int id, {required bool archived}) async {
    await _db.transaction((txn) async {
      if (archived) await _ensureAnotherActive(txn, id);
      await txn.update('wallets', {'is_archived': archived ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Number of transactions, transfers, bills and debts that use the wallet.
  Future<int> usageCount(int id) async {
    final rows = await _db.rawQuery(
      '''
      SELECT (SELECT COUNT(*) FROM transactions WHERE wallet_id = ?)
           + (SELECT COUNT(*) FROM transfers WHERE from_wallet_id = ? OR to_wallet_id = ?)
           + (SELECT COUNT(*) FROM bills WHERE wallet_id = ?)
           + (SELECT COUNT(*) FROM debts WHERE wallet_id = ? OR card_wallet_id = ?) AS n''',
      [id, id, id, id, id, id],
    );
    return rows.first['n'] as int;
  }

  /// Deletes a wallet that has no transactions, transfers, bills or debts. The built-in
  /// Cash wallet can only be archived.
  Future<void> delete(int id) async {
    final wallet = await byId(id);
    if (wallet == null) return;
    if (wallet.isSystem) throw StateError('The built-in wallet cannot be deleted');
    final count = await usageCount(id);
    if (count > 0) throw WalletInUseException(count);
    await _db.transaction((txn) async {
      if (!wallet.isArchived) await _ensureAnotherActive(txn, id);
      await txn.delete('wallets', where: 'id = ?', whereArgs: [id]);
    });
  }

  static Future<void> _ensureAnotherActive(Transaction txn, int id) async {
    final rows = await txn.rawQuery('SELECT COUNT(*) AS n FROM wallets WHERE is_archived = 0 AND id <> ?', [
      id,
    ]);
    if ((rows.first['n'] as int) == 0) throw const LastWalletException();
  }

  static String _validName(String raw) {
    final name = raw.trim();
    if (name.isEmpty || name.length > Wallet.maxNameLength) {
      throw ArgumentError.value(raw, 'name', 'must be 1-${Wallet.maxNameLength} characters');
    }
    return name;
  }

  static void _validOpening(int sen) {
    if (sen.abs() > Money.maxSen) {
      throw ArgumentError.value(sen, 'openingBalanceSen', 'must be within ±${Money.maxSen}');
    }
  }
}
