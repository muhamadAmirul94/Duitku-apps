import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/budget_cycle.dart';
import '../../../core/utils/date_utils.dart';
import '../../transactions/domain/category.dart';
import '../domain/budget.dart';

/// Thrown when a budget already exists for the chosen category (or overall).
class BudgetExistsException implements Exception {
  const BudgetExistsException();
}

class BudgetRepository {
  BudgetRepository(this._db);

  final Database _db;

  static const _select = '''
    SELECT b.id, b.category_id, b.amount_sen, b.rollover, b.start_month,
           c.type AS c_type, c.system_key AS c_system_key, c.name AS c_name,
           c.icon AS c_icon, c.color AS c_color, c.sort_order AS c_sort_order,
           c.is_archived AS c_is_archived
    FROM budgets b LEFT JOIN categories c ON c.id = b.category_id''';

  /// All budgets: overall first, then categories in display order.
  Future<List<Budget>> all() async {
    final rows = await _db.rawQuery('$_select ORDER BY b.category_id IS NOT NULL, c.sort_order, c.id');
    return rows.map(_fromRow).toList();
  }

  Future<Budget?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE b.id = ?', [id]);
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  /// Creates a budget that applies from [startMonth] onwards.
  Future<int> create(BudgetDraft draft, {required MonthKey startMonth}) async {
    _validate(draft.amountSen);
    await _checkCategory(draft.categoryId);
    final now = DateTime.now().millisecondsSinceEpoch;
    try {
      return await _db.insert('budgets', {
        'category_id': draft.categoryId,
        'amount_sen': draft.amountSen,
        'rollover': draft.rollover ? 1 : 0,
        'start_month': BudgetMonths.encode(startMonth),
        'created_at': now,
        'updated_at': now,
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const BudgetExistsException();
      rethrow;
    }
  }

  /// Changes the amount and rollover. The target cannot change.
  Future<void> update(int id, {required int amountSen, required bool rollover}) async {
    _validate(amountSen);
    final count = await _db.update(
      'budgets',
      {
        'amount_sen': amountSen,
        'rollover': rollover ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw StateError('Budget $id not found');
  }

  Future<void> delete(int id) => _db.delete('budgets', where: 'id = ?', whereArgs: [id]);

  /// Status of every budget that applies to [month], a budget month of [cycle].
  Future<List<BudgetStatus>> statuses(MonthKey month, {BudgetCycle cycle = BudgetCycle.calendar}) async {
    final budgets = (await all()).where((b) => b.appliesTo(month)).toList();
    if (budgets.isEmpty) return const [];

    // One pass over all expenses from the earliest month any budget needs.
    var from = month;
    for (final b in budgets) {
      if (b.rollover && BudgetMonths.encode(b.startMonth) < BudgetMonths.encode(from)) from = b.startMonth;
    }
    final spent = await _monthlyExpenses(from, month, cycle);

    return [
      for (final b in budgets)
        BudgetMonths.status(
          b,
          month,
          b.isOverall ? spent.total : (spent.byCategory[b.category!.id] ?? const {}),
          cycle: cycle,
        ),
    ];
  }

  /// Expense totals per budget month (encoded) for the whole range, overall and
  /// per category. Months are bucketed in Dart using local time.
  Future<({Map<int, int> total, Map<int, Map<int, int>> byCategory})> _monthlyExpenses(
    MonthKey from,
    MonthKey to,
    BudgetCycle cycle,
  ) async {
    final rows = await _db.query(
      'transactions',
      columns: ['category_id', 'amount_sen', 'occurred_at'],
      where: "type = 'expense' AND occurred_at >= ? AND occurred_at < ?",
      whereArgs: [cycle.start(from).millisecondsSinceEpoch, cycle.end(to).millisecondsSinceEpoch],
    );
    final total = <int, int>{};
    final byCategory = <int, Map<int, int>>{};
    for (final r in rows) {
      final month = BudgetMonths.encode(
        cycle.monthOf(DateTime.fromMillisecondsSinceEpoch(r['occurred_at'] as int)),
      );
      final sen = r['amount_sen'] as int;
      total[month] = (total[month] ?? 0) + sen;
      final perCategory = byCategory.putIfAbsent(r['category_id'] as int, () => {});
      perCategory[month] = (perCategory[month] ?? 0) + sen;
    }
    return (total: total, byCategory: byCategory);
  }

  static void _validate(int sen) {
    if (sen <= 0 || sen > Money.maxSen) {
      throw ArgumentError.value(sen, 'amountSen', 'must be between 1 and ${Money.maxSen}');
    }
  }

  Future<void> _checkCategory(int? categoryId) async {
    if (categoryId == null) return;
    final rows = await _db.query('categories', columns: ['type'], where: 'id = ?', whereArgs: [categoryId]);
    if (rows.isEmpty) throw ArgumentError('Unknown category $categoryId');
    if (rows.first['type'] != 'expense') throw ArgumentError('Budgets are only for expense categories');
  }

  static Budget _fromRow(Map<String, Object?> r) {
    final categoryId = r['category_id'] as int?;
    return Budget(
      id: r['id'] as int,
      amountSen: r['amount_sen'] as int,
      rollover: r['rollover'] == 1,
      startMonth: BudgetMonths.decode(r['start_month'] as int),
      category: categoryId == null
          ? null
          : Category.fromRow({
              'id': categoryId,
              'type': r['c_type'],
              'system_key': r['c_system_key'],
              'name': r['c_name'],
              'icon': r['c_icon'],
              'color': r['c_color'],
              'sort_order': r['c_sort_order'],
              'is_archived': r['c_is_archived'],
            }),
    );
  }
}
