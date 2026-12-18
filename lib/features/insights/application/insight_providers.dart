import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill.dart';
import '../../bills/domain/recurrence.dart';
import '../../budgets/application/budget_providers.dart';
import '../../budgets/domain/budget.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../../transactions/domain/transaction_type.dart';
import '../data/insight_repository.dart';
import '../domain/insights.dart';

final insightRepositoryProvider = Provider<InsightRepository>(
  (ref) => InsightRepository(ref.watch(databaseProvider)),
);

final insightPrefsProvider = FutureProvider.autoDispose<InsightPrefs>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(insightRepositoryProvider).prefs();
});

/// The insights to show now: none when turned off, dismissed ones left out.
final insightsProvider = FutureProvider.autoDispose<List<Insight>>((ref) async {
  ref.watch(dataRevisionProvider);
  final prefs = await ref.watch(insightPrefsProvider.future);
  if (!prefs.enabled) return const [];
  final repo = ref.watch(insightRepositoryProvider);
  final now = ref.watch(clockProvider)();
  final cycle = ref.watch(budgetCycleProvider);
  final data = await (
    repo.expensesSince(InsightEngine.since(now, cycle)),
    repo.bills(),
    repo.budgetCategoryIds(),
    repo.budgetableCategoryIds(),
  ).wait;
  final all = InsightEngine.compute(
    now: now,
    cycle: cycle,
    expenses: data.$1,
    bills: data.$2,
    budgetCategoryIds: data.$3,
    eligibleCategoryIds: data.$4,
  );
  return [
    for (final i in all)
      if (!prefs.dismissed.contains(i.id)) i,
  ];
});

final insightActionsProvider = Provider<InsightActions>((ref) => InsightActions(ref));

/// What the user can do with an insight. Every action is one they confirmed; nothing is paid,
/// moved or changed on its own.
class InsightActions {
  InsightActions(this._ref);

  final Ref _ref;

  InsightRepository get _repo => _ref.read(insightRepositoryProvider);

  void _bump() => _ref.read(dataRevisionProvider.notifier).bump();

  Future<void> setEnabled(bool enabled) async {
    final prefs = await _repo.prefs();
    await _repo.savePrefs(InsightPrefs(enabled: enabled, dismissed: prefs.dismissed));
    _bump();
  }

  Future<void> dismiss(Insight insight) async {
    final prefs = await _repo.prefs();
    await _repo.savePrefs(InsightPrefs(enabled: prefs.enabled, dismissed: {...prefs.dismissed, insight.id}));
    _bump();
  }

  /// Brings back every dismissed insight.
  Future<void> restoreDismissed() async {
    final prefs = await _repo.prefs();
    await _repo.savePrefs(InsightPrefs(enabled: prefs.enabled));
    _bump();
  }

  /// Turns a repeating payment into a monthly bill with a reminder the day before. A missed
  /// payment's bill is due on the day it was missed, so it shows as overdue with a Pay button.
  Future<int> addAsBill(RecurringPayment p) {
    final today = _ref.read(clockProvider)();
    return _ref
        .read(billActionsProvider)
        .create(
          BillDraft(
            type: TransactionType.expense,
            name: p.name.length > Bill.maxNameLength ? p.name.substring(0, Bill.maxNameLength) : p.name,
            amountSen: p.amountSen,
            categoryId: p.categoryId,
            walletId: p.walletId,
            frequency: Frequency.monthly,
            interval: 1,
            nextDue: p.nextDue(today),
            remindDaysBefore: 1,
          ),
        );
  }

  /// Sets the suggested budget for the category, from the current budget month.
  Future<void> setBudget(BudgetSuggestion s, {int? amountSen}) => _ref
      .read(budgetActionsProvider)
      .create(BudgetDraft(categoryId: s.categoryId, amountSen: amountSen ?? s.suggestedSen, rollover: false));
}
