import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../settings/application/settings_controller.dart';
import '../../transactions/application/transaction_providers.dart';
import '../../transactions/domain/finance_summary.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../wallets/application/wallet_providers.dart';

/// Current time source, overridable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

@immutable
class DashboardData {
  const DashboardData({
    required this.balanceSen,
    required this.month,
    required this.monthTotals,
    required this.last7Days,
    required this.expenseByCategory,
    required this.recent,
  });

  final int balanceSen;
  final MonthKey month;
  final PeriodTotals monthTotals;
  final List<DailyTotal> last7Days;
  final List<CategoryTotal> expenseByCategory;
  final List<MoneyTransaction> recent;

  bool get isEmpty => recent.isEmpty;
}

final dashboardProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  ref.watch(dataRevisionProvider);
  final repo = ref.watch(transactionRepositoryProvider);
  final now = ref.watch(clockProvider)();
  // "This month" is the budget month, which may start on a payday rather than the 1st.
  final cycle = ref.watch(budgetCycleProvider);
  final month = cycle.monthOf(now);
  final results = await (
    ref.watch(walletRepositoryProvider).totalBalance(),
    repo.totalsBetween(cycle.start(month), cycle.end(month)),
    repo.dailyExpenses(today: now),
    repo.categoryTotalsBetween(cycle.start(month), cycle.end(month), TransactionType.expense),
    repo.recent(limit: 5),
  ).wait;
  return DashboardData(
    balanceSen: results.$1,
    month: month,
    monthTotals: results.$2,
    last7Days: results.$3,
    expenseByCategory: results.$4,
    recent: results.$5,
  );
});
