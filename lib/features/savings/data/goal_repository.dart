import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';
import '../../wallets/data/transfer_repository.dart';
import '../../wallets/domain/transfer.dart';
import '../domain/goal.dart';

/// Taking out more than a goal holds.
class GoalWithdrawalTooHighException implements Exception {
  const GoalWithdrawalTooHighException(this.savedSen);

  final int savedSen;
}

/// All SQL for savings goals.
class GoalRepository {
  GoalRepository(this._db);

  final Database _db;

  // An entry's signed amount and date. A moved entry follows its transfer.
  static const _amount =
      'CASE WHEN x.id IS NULL THEN e.amount_sen WHEN e.amount_sen > 0 THEN x.amount_sen ELSE -x.amount_sen END';
  static const _date = 'COALESCE(x.occurred_at, e.occurred_at)';
  static const _entries = 'goal_entries e LEFT JOIN transfers x ON x.id = e.transfer_id';

  static const _select =
      '''
    SELECT g.*,
           (SELECT COALESCE(SUM($_amount), 0) FROM $_entries WHERE e.goal_id = g.id) AS saved,
           (SELECT COALESCE(SUM($_amount), 0) FROM $_entries WHERE e.goal_id = g.id AND $_date < ?1)
             AS saved_before
    FROM goals g''';

  /// Every goal with its saved amount as of [now].
  Future<List<GoalStatus>> statuses(DateTime now) async {
    final rows = await _db.rawQuery('$_select ORDER BY g.id', [_monthStart(now)]);
    return [for (final r in rows) _status(r, now)];
  }

  Future<GoalStatus?> statusById(int id, DateTime now) async {
    final rows = await _db.rawQuery('$_select WHERE g.id = ?2', [_monthStart(now), id]);
    return rows.isEmpty ? null : _status(rows.first, now);
  }

  Future<Goal?> byId(int id) async {
    final rows = await _db.query('goals', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Goal.fromRow(rows.first);
  }

  /// Newest first.
  Future<List<GoalEntry>> entries(int goalId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT e.id, e.transfer_id, $_amount AS amount, $_date AS at,
             CASE WHEN e.amount_sen > 0 THEN x.from_wallet_id ELSE x.to_wallet_id END AS other_wallet_id
      FROM $_entries
      WHERE e.goal_id = ?
      ORDER BY at DESC, e.id DESC''',
      [goalId],
    );
    return [
      for (final r in rows)
        GoalEntry(
          id: r['id']! as int,
          amountSen: r['amount']! as int,
          occurredAt: DateTime.fromMillisecondsSinceEpoch(r['at']! as int),
          transferId: r['transfer_id'] as int?,
          otherWalletId: r['other_wallet_id'] as int?,
        ),
    ];
  }

  /// Creates a goal. [alreadySavedSen] is recorded as money added on [now]
  /// without moving any money.
  Future<int> create(GoalDraft draft, {int alreadySavedSen = 0, required DateTime now}) async {
    final columns = await _validate(_db, draft);
    if (alreadySavedSen < 0 || alreadySavedSen > Money.maxSen) {
      throw ArgumentError.value(alreadySavedSen, 'alreadySavedSen');
    }
    return _db.transaction((txn) async {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final id = await txn.insert('goals', {...columns, 'created_at': stamp, 'updated_at': stamp});
      if (alreadySavedSen > 0) {
        await txn.insert('goal_entries', {
          'goal_id': id,
          'amount_sen': alreadySavedSen,
          'occurred_at': now.millisecondsSinceEpoch,
          'created_at': stamp,
        });
      }
      return id;
    });
  }

  Future<void> update(int id, GoalDraft draft) async {
    final columns = await _validate(_db, draft);
    final count = await _db.update(
      'goals',
      {...columns, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw StateError('Goal $id not found');
  }

  /// Closes a goal, or reopens it.
  Future<void> setArchived(int id, {required bool archived}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.update(
      'goals',
      {'archived_at': archived ? now : null, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes the goal and its entries. Transfers it made stay: the money
  /// really moved.
  Future<void> delete(int id) => _db.delete('goals', where: 'id = ?', whereArgs: [id]);

  /// Adds money to a goal. With [fromWalletId] (different from the goal's
  /// wallet), the money is also moved there as a transfer.
  Future<int> deposit(int goalId, {required int amountSen, required DateTime at, int? fromWalletId}) {
    return _db.transaction((txn) async {
      final goal = await _goal(txn, goalId);
      _checkAmount(amountSen);
      int? transferId;
      if (fromWalletId != null) {
        final goalWallet = goal.walletId;
        if (goalWallet == null) throw ArgumentError('This goal has no wallet to move money into');
        transferId = await TransferRepository(txn).insert(
          TransferDraft(
            fromWalletId: fromWalletId,
            toWalletId: goalWallet,
            amountSen: amountSen,
            occurredAt: at,
            note: goal.name,
          ),
        );
      }
      return _insertEntry(txn, goalId, amountSen, at, transferId);
    });
  }

  /// Takes money out of a goal, at most what it holds. With [toWalletId]
  /// (different from the goal's wallet), the money is also moved there.
  Future<int> withdraw(int goalId, {required int amountSen, required DateTime at, int? toWalletId}) {
    return _db.transaction((txn) async {
      final goal = await _goal(txn, goalId);
      _checkAmount(amountSen);
      final saved = await _saved(txn, goalId);
      if (amountSen > saved) throw GoalWithdrawalTooHighException(saved < 0 ? 0 : saved);
      int? transferId;
      if (toWalletId != null) {
        final goalWallet = goal.walletId;
        if (goalWallet == null) throw ArgumentError('This goal has no wallet to move money from');
        transferId = await TransferRepository(txn).insert(
          TransferDraft(
            fromWalletId: goalWallet,
            toWalletId: toWalletId,
            amountSen: amountSen,
            occurredAt: at,
            note: goal.name,
          ),
        );
      }
      return _insertEntry(txn, goalId, -amountSen, at, transferId);
    });
  }

  /// Removes an entry and undoes its transfer. Refused when the goal would
  /// end up below zero.
  Future<void> deleteEntry(int entryId) {
    return _db.transaction((txn) async {
      final rows = await txn.rawQuery(
        'SELECT e.goal_id, e.transfer_id, $_amount AS amount FROM $_entries '
        'WHERE e.id = ?',
        [entryId],
      );
      if (rows.isEmpty) return;
      final row = rows.first;
      final goalId = row['goal_id']! as int;
      final amount = row['amount']! as int;
      final saved = await _saved(txn, goalId);
      if (amount > 0 && saved - amount < 0) throw GoalWithdrawalTooHighException(saved);
      await txn.delete('goal_entries', where: 'id = ?', whereArgs: [entryId]);
      final transferId = row['transfer_id'] as int?;
      if (transferId != null) await txn.delete('transfers', where: 'id = ?', whereArgs: [transferId]);
    });
  }

  static Future<int> _insertEntry(Transaction txn, int goalId, int amountSen, DateTime at, int? transferId) =>
      txn.insert('goal_entries', {
        'goal_id': goalId,
        'amount_sen': amountSen,
        'transfer_id': transferId,
        'occurred_at': at.millisecondsSinceEpoch,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

  static Future<int> _saved(DatabaseExecutor db, int goalId) async {
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM($_amount), 0) AS n FROM $_entries WHERE e.goal_id = ?',
      [goalId],
    );
    return rows.first['n']! as int;
  }

  static Future<Goal> _goal(DatabaseExecutor db, int id) async {
    final rows = await db.query('goals', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw StateError('Goal $id not found');
    return Goal.fromRow(rows.first);
  }

  static void _checkAmount(int sen) {
    if (sen <= 0 || sen > Money.maxSen) {
      throw ArgumentError.value(sen, 'amountSen', 'must be between 1 and ${Money.maxSen}');
    }
  }

  static Future<Map<String, Object?>> _validate(DatabaseExecutor db, GoalDraft d) async {
    final name = d.name.trim();
    if (name.isEmpty || name.length > Goal.maxNameLength) {
      throw ArgumentError.value(d.name, 'name', 'must be 1-${Goal.maxNameLength} characters');
    }
    if (d.targetSen <= 0 || d.targetSen > Money.maxSen) {
      throw ArgumentError.value(d.targetSen, 'targetSen', 'must be between 1 and ${Money.maxSen}');
    }
    final date = d.targetDate;
    if (date != null && (date < 19000101 || date > 99991231)) throw ArgumentError.value(date, 'targetDate');
    final wallet = d.walletId;
    if (wallet != null) {
      final rows = await db.query('wallets', columns: ['id'], where: 'id = ?', whereArgs: [wallet]);
      if (rows.isEmpty) throw ArgumentError('Unknown wallet');
    }
    return {
      'kind': d.kind.dbValue,
      'name': name,
      'target_sen': d.targetSen,
      'target_date': date,
      'wallet_id': wallet,
    };
  }

  static int _monthStart(DateTime now) => AppDates.startOfMonth(AppDates.monthOf(now)).millisecondsSinceEpoch;

  static GoalStatus _status(Map<String, Object?> r, DateTime now) {
    final saved = r['saved']! as int;
    final before = r['saved_before']! as int;
    return GoalStatus(
      goal: Goal.fromRow(r),
      savedSen: saved < 0 ? 0 : saved,
      savedBeforeMonthSen: before < 0 ? 0 : before,
      today: AppDates.startOfDay(now),
    );
  }
}
