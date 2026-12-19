import 'package:sqflite/sqflite.dart';

import '../../../core/utils/budget_cycle.dart';
import '../../../core/utils/date_utils.dart';
import '../../budgets/data/budget_repository.dart';
import '../../budgets/domain/budget.dart';
import '../../wallets/data/wallet_repository.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/forecast.dart';
import '../domain/health.dart';

/// Reads what the forecast and health score need. Read-only; nothing leaves the phone.
class ForecastRepository {
  ForecastRepository(this._db);

  final Database _db;

  /// A month counts only when records started no later than this many days into it, so a
  /// half-recorded first month does not skew the averages.
  static const int firstMonthGraceDays = 7;

  /// Balance of active wallets that hold spendable money (credit cards and archived wallets left
  /// out).
  Future<int> spendableSen() async {
    final balances = await WalletRepository(_db).balances();
    return balances
        .where((b) => !b.wallet.isArchived && b.wallet.kind != WalletKind.creditCard)
        .fold<int>(0, (sum, b) => sum + b.balanceSen);
  }

  /// When the first transaction was recorded, or null when there are none.
  Future<DateTime?> firstRecordAt() async {
    final rows = await _db.rawQuery('SELECT MIN(occurred_at) AS first FROM transactions');
    final first = rows.first['first'] as int?;
    return first == null ? null : DateTime.fromMillisecondsSinceEpoch(first);
  }

  /// Everyday income and spending since [ForecastEngine.baselineFrom] up to the start of today:
  /// no bill payments, debt repayments or credit-card spending (cards are paid later as debts).
  Future<EverydayFlow> baseline(DateTime now) async {
    final today = AppDates.startOfDay(now);
    final days = ForecastEngine.baselineWindow(today: today, firstRecord: await firstRecordAt());
    if (days == 0) return EverydayFlow.none;
    final from = DateTime(today.year, today.month, today.day - days);
    final rows = await _db.rawQuery(
      '''
      SELECT t.type, COALESCE(SUM(t.amount_sen), 0) AS total
      FROM transactions t
      JOIN categories c ON c.id = t.category_id
      JOIN wallets w ON w.id = t.wallet_id
      WHERE t.occurred_at >= ? AND t.occurred_at < ?
        AND t.bill_id IS NULL AND t.debt_id IS NULL
        AND (c.system_key IS NULL OR c.system_key NOT IN ('debt_out', 'debt_in', 'zakat'))
        AND w.kind != ?
      GROUP BY t.type''',
      [from.millisecondsSinceEpoch, today.millisecondsSinceEpoch, WalletKind.creditCard.dbValue],
    );
    var spend = 0;
    var income = 0;
    for (final r in rows) {
      if (r['type'] == 'income') {
        income = r['total'] as int;
      } else {
        spend = r['total'] as int;
      }
    }
    return EverydayFlow(spendSen: spend, incomeSen: income, days: days);
  }

  /// The complete budget months before [now] that have records, newest first, at most
  /// [HealthEngine.months].
  Future<List<MonthKey>> healthMonths(DateTime now, BudgetCycle cycle) async {
    final first = await firstRecordAt();
    if (first == null) return const [];
    final current = cycle.monthOf(now);
    return [
      for (var i = 1; i <= HealthEngine.months; i++)
        if (_covered(cycle.start(AppDates.addMonths(current, -i)), first)) AppDates.addMonths(current, -i),
    ];
  }

  static bool _covered(DateTime monthStart, DateTime firstRecord) =>
      !AppDates.startOfDay(firstRecord)
          .isAfter(DateTime(monthStart.year, monthStart.month, monthStart.day + firstMonthGraceDays));

  /// Income and expenses in each month (transfers are a separate table and never count).
  Future<List<MonthFlow>> monthFlows(List<MonthKey> months, BudgetCycle cycle) async {
    final result = <MonthFlow>[];
    for (final m in months) {
      final rows = await _db.rawQuery(
        '''
        SELECT
          COALESCE(SUM(CASE WHEN type = 'income' THEN amount_sen END), 0) AS income,
          COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_sen END), 0) AS expense
        FROM transactions WHERE occurred_at >= ? AND occurred_at < ?''',
        [cycle.start(m).millisecondsSinceEpoch, cycle.end(m).millisecondsSinceEpoch],
      );
      result.add(MonthFlow(incomeSen: rows.first['income'] as int, expenseSen: rows.first['expense'] as int));
    }
    return result;
  }

  /// How many budgets applied in [months], and how many of them stayed within their limit.
  Future<({int checked, int kept})> budgetRecord(List<MonthKey> months, BudgetCycle cycle) async {
    final repo = BudgetRepository(_db);
    var checked = 0;
    var kept = 0;
    for (final m in months) {
      for (final s in await repo.statuses(m, cycle: cycle)) {
        checked++;
        if (s.level != BudgetLevel.over) kept++;
      }
    }
    return (checked: checked, kept: kept);
  }
}
