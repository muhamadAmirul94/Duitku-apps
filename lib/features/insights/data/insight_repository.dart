import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../domain/insights.dart';

/// Whether insights are on, and which ones the user dismissed.
class InsightPrefs {
  const InsightPrefs({this.enabled = true, this.dismissed = const {}});

  /// Oldest dismissals are dropped beyond this many.
  static const maxDismissed = 200;

  final bool enabled;
  final Set<String> dismissed;
}

/// Reads what the insight engine needs. Read-only apart from [savePrefs]; nothing leaves the phone.
class InsightRepository {
  InsightRepository(this._db);

  final Database _db;

  static const _kPrefs = 'insights_v1';

  /// Expenses from [since], with what marks them as bill payments or debt repayments.
  Future<List<SpendRow>> expensesSince(DateTime since) async {
    final rows = await _db.rawQuery(
      '''
      SELECT t.category_id, t.wallet_id, t.amount_sen, t.occurred_at, t.note, t.bill_id, t.debt_id,
             c.system_key
      FROM transactions t JOIN categories c ON c.id = t.category_id
      WHERE t.type = 'expense' AND t.occurred_at >= ?''',
      [since.millisecondsSinceEpoch],
    );
    return [
      for (final r in rows)
        SpendRow(
          categoryId: r['category_id'] as int,
          walletId: r['wallet_id'] as int,
          amountSen: r['amount_sen'] as int,
          at: DateTime.fromMillisecondsSinceEpoch(r['occurred_at'] as int),
          note: r['note'] as String?,
          fromBill: r['bill_id'] != null,
          // Zakat is a yearly obligation, not everyday spending: kept out like debt repayments.
          isDebt: r['debt_id'] != null || r['system_key'] == 'debt_out' || r['system_key'] == 'zakat',
        ),
    ];
  }

  /// Expense bills, active or paused.
  Future<List<KnownBill>> bills() async {
    final rows = await _db.query(
      'bills',
      columns: ['name', 'amount_sen', 'category_id'],
      where: "type = 'expense'",
    );
    return [
      for (final r in rows)
        KnownBill(
          name: r['name'] as String,
          amountSen: r['amount_sen'] as int,
          categoryId: r['category_id'] as int,
        ),
    ];
  }

  /// Categories that already have their own budget.
  Future<Set<int>> budgetCategoryIds() async {
    final rows = await _db.query('budgets', columns: ['category_id'], where: 'category_id IS NOT NULL');
    return {for (final r in rows) r['category_id'] as int};
  }

  /// Expense categories a budget can be suggested for: not archived, not debt repayments.
  Future<Set<int>> budgetableCategoryIds() async {
    final rows = await _db.query(
      'categories',
      columns: ['id'],
      where: "type = 'expense' AND is_archived = 0 AND (system_key IS NULL OR system_key != 'debt_out')",
    );
    return {for (final r in rows) r['id'] as int};
  }

  Future<InsightPrefs> prefs() async {
    final rows = await _db.query('settings', columns: ['value'], where: 'key = ?', whereArgs: [_kPrefs]);
    if (rows.isEmpty) return const InsightPrefs();
    try {
      final json = jsonDecode(rows.first['value'] as String) as Map<String, dynamic>;
      return InsightPrefs(
        enabled: json['enabled'] != false,
        dismissed: {for (final id in (json['dismissed'] as List? ?? const [])) id as String},
      );
    } on Object {
      return const InsightPrefs();
    }
  }

  Future<void> savePrefs(InsightPrefs prefs) async {
    final dismissed = prefs.dismissed.toList();
    final kept = dismissed.length > InsightPrefs.maxDismissed
        ? dismissed.sublist(dismissed.length - InsightPrefs.maxDismissed)
        : dismissed;
    await _db.insert('settings', {
      'key': _kPrefs,
      'value': jsonEncode({'enabled': prefs.enabled, 'dismissed': kept}),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
