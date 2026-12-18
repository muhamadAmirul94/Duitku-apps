import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/category.dart';
import '../domain/finance_summary.dart';
import '../domain/money_transaction.dart';
import '../domain/transaction_query.dart';
import '../domain/transaction_type.dart';

/// All SQL for categories and transactions. Sums are computed by SQLite on
/// INTEGER sen columns, so totals are exact.
class TransactionRepository {
  /// Accepts a database or an open transaction, so other repositories can
  /// record a transaction as part of a larger atomic write.
  TransactionRepository(this._db);

  final DatabaseExecutor _db;

  static const _select = '''
    SELECT t.id, t.type, t.amount_sen, t.note, t.occurred_at,
           c.id AS c_id, c.type AS c_type, c.system_key AS c_system_key,
           c.name AS c_name, c.icon AS c_icon, c.color AS c_color,
           c.sort_order AS c_sort_order, c.is_archived AS c_is_archived,
           w.id AS w_id, w.kind AS w_kind, w.system_key AS w_system_key, w.name AS w_name,
           w.color AS w_color, w.opening_balance_sen AS w_opening_balance_sen,
           w.sort_order AS w_sort_order, w.is_archived AS w_is_archived,
           (SELECT COUNT(*) FROM receipts r WHERE r.transaction_id = t.id) AS receipt_count
    FROM transactions t
    JOIN categories c ON c.id = t.category_id
    JOIN wallets w ON w.id = t.wallet_id''';

  // ---------------------------------------------------------------- categories

  Future<List<Category>> categories(TransactionType type) async {
    final rows = await _db.query(
      'categories',
      where: 'type = ? AND is_archived = 0',
      whereArgs: [type.dbValue],
      orderBy: 'sort_order, id',
    );
    return rows.map(Category.fromRow).toList();
  }

  // -------------------------------------------------------------------- writes

  /// Records a transaction. [billId] links a payment of a bill and [debtId]
  /// a loan or repayment of a debt; they are set only here, so editing the
  /// transaction later keeps the links.
  Future<int> insert(TransactionDraft draft, {int? billId, int? debtId}) async {
    _validate(draft);
    await _checkCategory(draft);
    await _checkWallet(draft);
    final now = DateTime.now().millisecondsSinceEpoch;
    return _db.insert('transactions', {
      ..._draftColumns(draft),
      'bill_id': ?billId,
      'debt_id': ?debtId,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> update(int id, TransactionDraft draft) async {
    _validate(draft);
    await _checkCategory(draft);
    await _checkWallet(draft);
    final count = await _db.update(
      'transactions',
      {..._draftColumns(draft), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw StateError('Transaction $id not found');
  }

  Future<void> delete(int id) => _db.delete('transactions', where: 'id = ?', whereArgs: [id]);

  // --------------------------------------------------------------------- reads

  Future<MoneyTransaction?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE t.id = ?', [id]);
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  /// Transactions in [month], newest first. With [walletId], only that
  /// wallet's transactions.
  Future<List<MoneyTransaction>> inMonth(MonthKey month, {int? walletId}) async {
    final rows = await _db.rawQuery(
      '$_select WHERE t.occurred_at >= ? AND t.occurred_at < ? '
      '${walletId == null ? '' : 'AND t.wallet_id = ? '}'
      'ORDER BY t.occurred_at DESC, t.id DESC',
      [_ms(AppDates.startOfMonth(month)), _ms(AppDates.endOfMonth(month)), ?walletId],
    );
    return rows.map(_fromRow).toList();
  }

  /// Payments recorded for a bill, newest first.
  Future<List<MoneyTransaction>> forBill(int billId, {int limit = 12}) async {
    final rows = await _db.rawQuery(
      '$_select WHERE t.bill_id = ? ORDER BY t.occurred_at DESC, t.id DESC LIMIT ?',
      [billId, limit],
    );
    return rows.map(_fromRow).toList();
  }

  /// Transactions linked to a debt (the loan itself and repayments), newest first.
  Future<List<MoneyTransaction>> forDebt(int debtId, {int limit = 12}) async {
    final rows = await _db.rawQuery(
      '$_select WHERE t.debt_id = ? ORDER BY t.occurred_at DESC, t.id DESC LIMIT ?',
      [debtId, limit],
    );
    return rows.map(_fromRow).toList();
  }

  /// Transactions matching [q], newest first. Transfers are never included.
  Future<List<MoneyTransaction>> search(TransactionQuery q) async {
    final where = <String>[];
    final args = <Object?>[];
    if (q.start != null) {
      where.add('t.occurred_at >= ?');
      args.add(_ms(q.start!));
    }
    if (q.end != null) {
      where.add('t.occurred_at < ?');
      args.add(_ms(q.end!));
    }
    if (q.walletId != null) {
      where.add('t.wallet_id = ?');
      args.add(q.walletId);
    }
    if (q.type != null) {
      where.add('t.type = ?');
      args.add(q.type!.dbValue);
    }
    if (q.categoryId != null) {
      where.add('t.category_id = ?');
      args.add(q.categoryId);
    }
    if (q.hasText) {
      final text = q.text.trim();
      final escaped = text.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
      final any = <String>["t.note LIKE ? ESCAPE '\\'"];
      args.add('%$escaped%');
      final amount = Money.parseToSen(text);
      if (amount != null && amount > 0) {
        any.add('t.amount_sen = ?');
        args.add(amount);
      }
      if (q.textCategoryIds.isNotEmpty) {
        any.add('t.category_id IN (${List.filled(q.textCategoryIds.length, '?').join(', ')})');
        args.addAll(q.textCategoryIds);
      }
      if (q.textWalletIds.isNotEmpty) {
        any.add('t.wallet_id IN (${List.filled(q.textWalletIds.length, '?').join(', ')})');
        args.addAll(q.textWalletIds);
      }
      where.add('(${any.join(' OR ')})');
    }
    final rows = await _db.rawQuery(
      '$_select ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')} '}'
      'ORDER BY t.occurred_at DESC, t.id DESC${q.limit == null ? '' : ' LIMIT ${q.limit}'}',
      args,
    );
    return rows.map(_fromRow).toList();
  }

  /// Every category, archived ones included (for search and reports).
  Future<List<Category>> allCategories() async {
    final rows = await _db.query('categories', orderBy: 'type, sort_order, id');
    return rows.map(Category.fromRow).toList();
  }

  Future<List<MoneyTransaction>> recent({int limit = 5}) async {
    final rows = await _db.rawQuery('$_select ORDER BY t.occurred_at DESC, t.id DESC LIMIT ?', [limit]);
    return rows.map(_fromRow).toList();
  }

  Future<PeriodTotals> totalsBetween(DateTime start, DateTime endExclusive) async {
    final rows = await _db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income'  THEN amount_sen END), 0) AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_sen END), 0) AS expense
      FROM transactions WHERE occurred_at >= ? AND occurred_at < ?''',
      [_ms(start), _ms(endExclusive)],
    );
    return PeriodTotals(incomeSen: rows.first['income'] as int, expenseSen: rows.first['expense'] as int);
  }

  Future<PeriodTotals> monthTotals(MonthKey month) =>
      totalsBetween(AppDates.startOfMonth(month), AppDates.endOfMonth(month));

  /// Expense totals for each of the [days] days ending today (oldest first).
  /// Days without spending are included with 0.
  Future<List<DailyTotal>> dailyExpenses({required DateTime today, int days = 7}) async {
    final start = AppDates.startOfDay(today).subtract(Duration(days: days - 1));
    final end = AppDates.startOfDay(today).add(const Duration(days: 1));
    final rows = await _db.query(
      'transactions',
      columns: ['amount_sen', 'occurred_at'],
      where: "type = 'expense' AND occurred_at >= ? AND occurred_at < ?",
      whereArgs: [_ms(start), _ms(end)],
    );
    // Bucket by local calendar day in Dart (SQLite has no device timezone).
    final totals = List<int>.filled(days, 0);
    for (final row in rows) {
      final date = DateTime.fromMillisecondsSinceEpoch(row['occurred_at'] as int);
      final index = AppDates.startOfDay(date).difference(start).inDays;
      if (index >= 0 && index < days) totals[index] += row['amount_sen'] as int;
    }
    return [
      for (var i = 0; i < days; i++)
        DailyTotal(day: DateTime(start.year, start.month, start.day + i), expenseSen: totals[i]),
    ];
  }

  /// Totals per category for a month, largest first.
  Future<List<CategoryTotal>> categoryTotals(MonthKey month, TransactionType type) =>
      categoryTotalsBetween(AppDates.startOfMonth(month), AppDates.endOfMonth(month), type);

  /// Totals per category from [start] up to [endExclusive], largest first.
  Future<List<CategoryTotal>> categoryTotalsBetween(
    DateTime start,
    DateTime endExclusive,
    TransactionType type,
  ) async {
    final rows = await _db.rawQuery(
      '''
      SELECT c.*, SUM(t.amount_sen) AS total
      FROM transactions t JOIN categories c ON c.id = t.category_id
      WHERE t.type = ? AND t.occurred_at >= ? AND t.occurred_at < ?
      GROUP BY c.id ORDER BY total DESC''',
      [type.dbValue, _ms(start), _ms(endExclusive)],
    );
    return rows
        .map((r) => CategoryTotal(category: Category.fromRow(r), totalSen: r['total'] as int))
        .toList();
  }

  // ------------------------------------------------------------------ helpers

  static int _ms(DateTime d) => d.millisecondsSinceEpoch;

  static Map<String, Object?> _draftColumns(TransactionDraft d) {
    final note = d.note?.trim();
    return {
      'type': d.type.dbValue,
      'amount_sen': d.amountSen,
      'category_id': d.categoryId,
      'wallet_id': d.walletId,
      'note': (note == null || note.isEmpty) ? null : note,
      'occurred_at': _ms(d.occurredAt),
    };
  }

  static void _validate(TransactionDraft d) {
    if (d.amountSen <= 0 || d.amountSen > Money.maxSen) {
      throw ArgumentError.value(d.amountSen, 'amountSen', 'must be between 1 and ${Money.maxSen}');
    }
  }

  Future<void> _checkCategory(TransactionDraft d) async {
    final rows = await _db.query('categories', columns: ['type'], where: 'id = ?', whereArgs: [d.categoryId]);
    if (rows.isEmpty) throw ArgumentError('Unknown category ${d.categoryId}');
    if (rows.first['type'] != d.type.dbValue) {
      throw ArgumentError('Category ${d.categoryId} is not a ${d.type.dbValue} category');
    }
  }

  Future<void> _checkWallet(TransactionDraft d) async {
    final rows = await _db.query('wallets', columns: ['id'], where: 'id = ?', whereArgs: [d.walletId]);
    if (rows.isEmpty) throw ArgumentError('Unknown wallet ${d.walletId}');
  }

  static MoneyTransaction _fromRow(Map<String, Object?> r) => MoneyTransaction(
    id: r['id'] as int,
    type: TransactionType.fromDb(r['type'] as String),
    amountSen: r['amount_sen'] as int,
    note: r['note'] as String?,
    occurredAt: DateTime.fromMillisecondsSinceEpoch(r['occurred_at'] as int),
    receiptCount: r['receipt_count'] as int? ?? 0,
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
