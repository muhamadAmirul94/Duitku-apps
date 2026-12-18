import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../data/budget_repository.dart';
import '../domain/budget.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(ref.watch(databaseProvider)),
);

final budgetsProvider = FutureProvider.autoDispose<List<Budget>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(budgetRepositoryProvider).all();
});

/// Read once when the form opens (see categoryByIdProvider).
final budgetByIdProvider = FutureProvider.autoDispose.family<Budget?, int>((ref, id) {
  return ref.watch(budgetRepositoryProvider).byId(id);
});

/// Status of every budget for a month; overall budget first.
final budgetStatusesProvider = FutureProvider.autoDispose.family<List<BudgetStatus>, MonthKey>((ref, month) {
  ref.watch(dataRevisionProvider);
  return ref.watch(budgetRepositoryProvider).statuses(month, cycle: ref.watch(budgetCycleProvider));
});

/// Budget statuses for the current budget month (per [clockProvider]).
final currentBudgetStatusesProvider = FutureProvider.autoDispose<List<BudgetStatus>>((ref) {
  final month = ref.watch(budgetCycleProvider).monthOf(ref.watch(clockProvider)());
  return ref.watch(budgetStatusesProvider(month).future);
});

final budgetActionsProvider = Provider<BudgetActions>((ref) => BudgetActions(ref));

class BudgetActions {
  BudgetActions(this._ref);

  final Ref _ref;

  BudgetRepository get _repo => _ref.read(budgetRepositoryProvider);

  void _bump() => _ref.read(dataRevisionProvider.notifier).bump();

  /// New budgets start in the current budget month.
  Future<void> create(BudgetDraft draft) async {
    await _repo.create(draft, startMonth: _ref.read(budgetCycleProvider).monthOf(_ref.read(clockProvider)()));
    _bump();
  }

  Future<void> update(int id, {required int amountSen, required bool rollover}) async {
    await _repo.update(id, amountSen: amountSen, rollover: rollover);
    _bump();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    _bump();
  }
}
