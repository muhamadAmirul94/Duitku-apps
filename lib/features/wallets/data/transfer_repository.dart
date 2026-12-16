import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';
import '../domain/transfer.dart';
import '../domain/wallet.dart';

/// All SQL for transfers between wallets.
class TransferRepository {
  /// Accepts a database or an open transaction.
  TransferRepository(this._db);

  final DatabaseExecutor _db;

  static const _select = '''
    SELECT x.id, x.amount_sen, x.note, x.occurred_at,
           f.id AS f_id, f.kind AS f_kind, f.system_key AS f_system_key, f.name AS f_name,
           f.color AS f_color, f.opening_balance_sen AS f_opening_balance_sen,
           f.sort_order AS f_sort_order, f.is_archived AS f_is_archived,
           t.id AS t_id, t.kind AS t_kind, t.system_key AS t_system_key, t.name AS t_name,
           t.color AS t_color, t.opening_balance_sen AS t_opening_balance_sen,
           t.sort_order AS t_sort_order, t.is_archived AS t_is_archived
    FROM transfers x
    JOIN wallets f ON f.id = x.from_wallet_id
    JOIN wallets t ON t.id = x.to_wallet_id''';

  Future<int> insert(TransferDraft draft) async {
    await _validate(draft);
    final now = DateTime.now().millisecondsSinceEpoch;
    return _db.insert('transfers', {..._columns(draft), 'created_at': now, 'updated_at': now});
  }

  Future<void> update(int id, TransferDraft draft) async {
    await _validate(draft);
    final count = await _db.update(
      'transfers',
      {..._columns(draft), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw StateError('Transfer $id not found');
  }

  Future<void> delete(int id) => _db.delete('transfers', where: 'id = ?', whereArgs: [id]);

  Future<Transfer?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE x.id = ?', [id]);
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  /// Transfers in [month], newest first. With [walletId], only transfers
  /// into or out of that wallet.
  Future<List<Transfer>> inMonth(MonthKey month, {int? walletId}) async {
    final rows = await _db.rawQuery(
      '$_select WHERE x.occurred_at >= ? AND x.occurred_at < ? '
      '${walletId == null ? '' : 'AND (x.from_wallet_id = ? OR x.to_wallet_id = ?) '}'
      'ORDER BY x.occurred_at DESC, x.id DESC',
      [
        AppDates.startOfMonth(month).millisecondsSinceEpoch,
        AppDates.endOfMonth(month).millisecondsSinceEpoch,
        if (walletId != null) ...[walletId, walletId],
      ],
    );
    return rows.map(_fromRow).toList();
  }

  /// Transfers into [walletId], newest first (payments to a credit card).
  Future<List<Transfer>> into(int walletId, {int limit = 12}) async {
    final rows = await _db.rawQuery(
      '$_select WHERE x.to_wallet_id = ? ORDER BY x.occurred_at DESC, x.id DESC LIMIT ?',
      [walletId, limit],
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> _validate(TransferDraft d) async {
    if (d.amountSen <= 0 || d.amountSen > Money.maxSen) {
      throw ArgumentError.value(d.amountSen, 'amountSen', 'must be between 1 and ${Money.maxSen}');
    }
    if (d.fromWalletId == d.toWalletId) throw ArgumentError('A transfer needs two different wallets');
    final rows = await _db.rawQuery('SELECT COUNT(*) AS n FROM wallets WHERE id IN (?, ?)', [
      d.fromWalletId,
      d.toWalletId,
    ]);
    if ((rows.first['n'] as int) != 2) throw ArgumentError('Unknown wallet');
  }

  static Map<String, Object?> _columns(TransferDraft d) {
    final note = d.note?.trim();
    return {
      'from_wallet_id': d.fromWalletId,
      'to_wallet_id': d.toWalletId,
      'amount_sen': d.amountSen,
      'note': (note == null || note.isEmpty) ? null : note,
      'occurred_at': d.occurredAt.millisecondsSinceEpoch,
    };
  }

  static Wallet _wallet(Map<String, Object?> r, String p) => Wallet.fromRow({
    'id': r['${p}_id'],
    'kind': r['${p}_kind'],
    'system_key': r['${p}_system_key'],
    'name': r['${p}_name'],
    'color': r['${p}_color'],
    'opening_balance_sen': r['${p}_opening_balance_sen'],
    'sort_order': r['${p}_sort_order'],
    'is_archived': r['${p}_is_archived'],
  });

  static Transfer _fromRow(Map<String, Object?> r) => Transfer(
    id: r['id'] as int,
    from: _wallet(r, 'f'),
    to: _wallet(r, 't'),
    amountSen: r['amount_sen'] as int,
    note: r['note'] as String?,
    occurredAt: DateTime.fromMillisecondsSinceEpoch(r['occurred_at'] as int),
  );
}
