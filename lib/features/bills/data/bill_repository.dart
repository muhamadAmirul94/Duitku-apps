import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';
import '../../debts/data/debt_repository.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/bill.dart';
import '../domain/recurrence.dart';

/// All SQL for bills and recurring income.
class BillRepository {
  BillRepository(this._db);

  final Database _db;

  static const _select = '''
    SELECT b.*,
           c.id AS c_id, c.type AS c_type, c.system_key AS c_system_key, c.name AS c_name,
           c.icon AS c_icon, c.color AS c_color, c.sort_order AS c_sort_order,
           c.is_archived AS c_is_archived,
           w.id AS w_id, w.kind AS w_kind, w.system_key AS w_system_key, w.name AS w_name,
           w.color AS w_color, w.opening_balance_sen AS w_opening_balance_sen,
           w.sort_order AS w_sort_order, w.is_archived AS w_is_archived
    FROM bills b
    JOIN categories c ON c.id = b.category_id
    JOIN wallets w ON w.id = b.wallet_id''';

  /// Every bill. Ordering by due date happens in Dart, where it is computed.
  Future<List<Bill>> all() async {
    final rows = await _db.rawQuery('$_select ORDER BY b.id');
    return rows.map(_fromRow).toList();
  }

  Future<Bill?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE b.id = ?', [id]);
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<int> create(BillDraft draft) async {
    await _validate(draft);
    final now = DateTime.now().millisecondsSinceEpoch;
    return _db.insert('bills', {
      ..._columns(draft),
      'start_date': AppDates.dateKey(draft.nextDue),
      'next_index': 0,
      'created_at': now,
      'updated_at': now,
    });
  }

  /// Updates a bill. The schedule is restarted from [BillDraft.nextDue] only
  /// when the due date, frequency or interval changed, so a monthly bill on
  /// the 31st keeps its day after short months.
  Future<void> update(int id, BillDraft draft) async {
    final bill = await byId(id);
    if (bill == null) throw StateError('Bill $id not found');
    await _validate(draft);
    final scheduleChanged =
        !AppDates.isSameDay(draft.nextDue, bill.nextDue) ||
        draft.frequency != bill.frequency ||
        draft.interval != bill.interval;
    await _db.update(
      'bills',
      {
        ..._columns(draft),
        if (scheduleChanged) ...{'start_date': AppDates.dateKey(draft.nextDue), 'next_index': 0},
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes a bill. Payments already recorded stay as transactions.
  Future<void> delete(int id) => _db.delete('bills', where: 'id = ?', whereArgs: [id]);

  Future<void> setActive(int id, {required bool active}) => _db.update(
    'bills',
    {'is_active': active ? 1 : 0, 'updated_at': DateTime.now().millisecondsSinceEpoch},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Records the current occurrence as paid (or received): one transaction
  /// with the bill's category, linked to the bill, and the bill moves to its
  /// next due date. Both happen atomically. A debt's reminder bill also
  /// records a repayment of the debt, which cannot exceed what is owed.
  Future<int> pay(int id, {required int amountSen, required int walletId, required DateTime paidAt}) {
    return _db.transaction((txn) async {
      final rows = await txn.query('bills', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) throw StateError('Bill $id not found');
      final row = rows.first;
      final debtId = row['debt_id'] as int?;
      if (debtId != null) await DebtRepository.checkRepayment(txn, debtId, amountSen);
      final transactionId = await TransactionRepository(txn).insert(
        TransactionDraft(
          type: TransactionType.fromDb(row['type']! as String),
          amountSen: amountSen,
          categoryId: row['category_id']! as int,
          walletId: walletId,
          occurredAt: paidAt,
          note: row['name']! as String,
        ),
        billId: id,
        debtId: debtId,
      );
      await advanceOccurrence(txn, id);
      if (debtId != null) await DebtRepository.afterRepayment(txn, debtId);
      return transactionId;
    });
  }

  /// Moves to the next due date without recording a payment.
  Future<void> skip(int id) => _db.transaction((txn) => advanceOccurrence(txn, id));

  /// Payments recorded for a bill, newest first.
  Future<List<MoneyTransaction>> payments(int billId, {int limit = 12}) =>
      TransactionRepository(_db).forBill(billId, limit: limit);

  /// Moves bill [id] to its next due date inside an open write.
  static Future<void> advanceOccurrence(DatabaseExecutor txn, int id) async {
    final count = await txn.rawUpdate(
      'UPDATE bills SET next_index = next_index + 1, updated_at = ? WHERE id = ?',
      [DateTime.now().millisecondsSinceEpoch, id],
    );
    if (count == 0) throw StateError('Bill $id not found');
  }

  Future<void> _validate(BillDraft d) async {
    final name = d.name.trim();
    if (name.isEmpty || name.length > Bill.maxNameLength) {
      throw ArgumentError.value(d.name, 'name', 'must be 1-${Bill.maxNameLength} characters');
    }
    if (d.amountSen <= 0 || d.amountSen > Money.maxSen) {
      throw ArgumentError.value(d.amountSen, 'amountSen', 'must be between 1 and ${Money.maxSen}');
    }
    if (d.interval < 1 || d.interval > Bill.maxInterval) {
      throw ArgumentError.value(d.interval, 'interval', 'must be between 1 and ${Bill.maxInterval}');
    }
    final remind = d.remindDaysBefore;
    if (remind != null && (remind < 0 || remind > 30)) {
      throw ArgumentError.value(remind, 'remindDaysBefore', 'must be between 0 and 30');
    }
    final category = await _db.query(
      'categories',
      columns: ['type'],
      where: 'id = ?',
      whereArgs: [d.categoryId],
    );
    if (category.isEmpty || category.first['type'] != d.type.dbValue) {
      throw ArgumentError('Category ${d.categoryId} is not a ${d.type.dbValue} category');
    }
    final wallet = await _db.query('wallets', columns: ['id'], where: 'id = ?', whereArgs: [d.walletId]);
    if (wallet.isEmpty) throw ArgumentError('Unknown wallet ${d.walletId}');
  }

  static Map<String, Object?> _columns(BillDraft d) => {
    'type': d.type.dbValue,
    'name': d.name.trim(),
    'amount_sen': d.amountSen,
    'category_id': d.categoryId,
    'wallet_id': d.walletId,
    'frequency': d.frequency.dbValue,
    'interval_count': d.interval,
    'remind_days': d.remindDaysBefore,
    'is_active': d.isActive ? 1 : 0,
  };

  static Bill _fromRow(Map<String, Object?> r) => Bill(
    id: r['id']! as int,
    type: TransactionType.fromDb(r['type']! as String),
    name: r['name']! as String,
    amountSen: r['amount_sen']! as int,
    frequency: Frequency.fromDb(r['frequency']! as String),
    interval: r['interval_count']! as int,
    startDate: AppDates.fromDateKey(r['start_date']! as int),
    nextIndex: r['next_index']! as int,
    remindDaysBefore: r['remind_days'] as int?,
    isActive: r['is_active'] == 1,
    debtId: r['debt_id'] as int?,
    category: Category.fromRow({
      'id': r['c_id'],
      'type': r['c_type'],
      'system_key': r['c_system_key'],
      'name': r['c_name'],
      'icon': r['c_icon'],
      'color': r['c_color'],
      'sort_order': r['c_sort_order'],
      'is_archived': r['c_is_archived'],
    }),
    wallet: Wallet.fromRow({
      'id': r['w_id'],
      'kind': r['w_kind'],
      'system_key': r['w_system_key'],
      'name': r['w_name'],
      'color': r['w_color'],
      'opening_balance_sen': r['w_opening_balance_sen'],
      'sort_order': r['w_sort_order'],
      'is_archived': r['w_is_archived'],
    }),
  );
}
