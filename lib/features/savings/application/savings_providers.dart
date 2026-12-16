import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../data/goal_repository.dart';
import '../data/savings_account_repository.dart';
import '../domain/goal.dart';
import '../domain/savings_account.dart';

final goalRepositoryProvider = Provider<GoalRepository>((ref) => GoalRepository(ref.watch(databaseProvider)));

final savingsAccountRepositoryProvider = Provider<SavingsAccountRepository>(
  (ref) => SavingsAccountRepository(ref.watch(databaseProvider)),
);

/// Every goal and tracked savings account.
class SavingsOverview {
  SavingsOverview({required this.goals, required this.accounts});

  final List<GoalStatus> goals;
  final List<SavingsAccountStatus> accounts;

  bool get isEmpty => goals.isEmpty && accounts.isEmpty;

  /// Open goals: dated ones by target date, then undated ones, oldest first.
  late final List<GoalStatus> active = goals.where((g) => !g.goal.isArchived).toList()
    ..sort((a, b) {
      final da = a.goal.targetDate ?? 99999999;
      final db = b.goal.targetDate ?? 99999999;
      return da != db ? da.compareTo(db) : a.goal.id.compareTo(b.goal.id);
    });

  /// Closed goals, most recently closed first.
  late final List<GoalStatus> completed = goals.where((g) => g.goal.isArchived).toList()
    ..sort((a, b) => b.goal.archivedAt!.compareTo(a.goal.archivedAt!));

  int get activeSavedSen => active.fold(0, (sum, g) => sum + g.savedSen);

  int get activeTargetSen => active.fold(0, (sum, g) => sum + g.targetSen);

  int get accountsTotalSen => accounts.fold(0, (sum, a) => sum + a.balanceSen);
}

final savingsOverviewProvider = FutureProvider.autoDispose<SavingsOverview>((ref) async {
  ref.watch(dataRevisionProvider);
  final now = ref.watch(clockProvider)();
  final goals = await ref.watch(goalRepositoryProvider).statuses(now);
  final accounts = await ref.watch(savingsAccountRepositoryProvider).statuses(now);
  return SavingsOverview(goals: goals, accounts: accounts);
});

final goalStatusProvider = FutureProvider.autoDispose.family<GoalStatus?, int>((ref, id) {
  ref.watch(dataRevisionProvider);
  return ref.watch(goalRepositoryProvider).statusById(id, ref.watch(clockProvider)());
});

final goalEntriesProvider = FutureProvider.autoDispose.family<List<GoalEntry>, int>((ref, id) {
  ref.watch(dataRevisionProvider);
  return ref.watch(goalRepositoryProvider).entries(id);
});

/// Read once when the edit form opens; not refreshed on writes.
final goalByIdProvider = FutureProvider.autoDispose.family<Goal?, int>((ref, id) {
  return ref.watch(goalRepositoryProvider).byId(id);
});

final savingsAccountStatusProvider = FutureProvider.autoDispose.family<SavingsAccountStatus?, int>((ref, id) {
  ref.watch(dataRevisionProvider);
  return ref.watch(savingsAccountRepositoryProvider).statusById(id, ref.watch(clockProvider)());
});

/// Read once when the edit form opens; not refreshed on writes.
final savingsAccountByIdProvider = FutureProvider.autoDispose.family<SavingsAccount?, int>((ref, id) async {
  final status = await ref.watch(savingsAccountRepositoryProvider).statusById(id, DateTime.now());
  return status?.account;
});

final savingsActionsProvider = Provider<SavingsActions>((ref) => SavingsActions(ref));

/// Goal and savings account writes. Each one bumps [dataRevisionProvider].
class SavingsActions {
  SavingsActions(this._ref);

  final Ref _ref;

  GoalRepository get _goals => _ref.read(goalRepositoryProvider);

  SavingsAccountRepository get _accounts => _ref.read(savingsAccountRepositoryProvider);

  Future<T> _write<T>(Future<T> Function() op) async {
    final result = await op();
    _ref.read(dataRevisionProvider.notifier).bump();
    return result;
  }

  Future<int> createGoal(GoalDraft draft, {int alreadySavedSen = 0}) =>
      _write(() => _goals.create(draft, alreadySavedSen: alreadySavedSen, now: _ref.read(clockProvider)()));

  Future<void> updateGoal(int id, GoalDraft draft) => _write(() => _goals.update(id, draft));

  Future<void> setGoalArchived(int id, {required bool archived}) =>
      _write(() => _goals.setArchived(id, archived: archived));

  Future<void> deleteGoal(int id) => _write(() => _goals.delete(id));

  Future<int> deposit(int goalId, {required int amountSen, required DateTime at, int? fromWalletId}) =>
      _write(() => _goals.deposit(goalId, amountSen: amountSen, at: at, fromWalletId: fromWalletId));

  Future<int> withdraw(int goalId, {required int amountSen, required DateTime at, int? toWalletId}) =>
      _write(() => _goals.withdraw(goalId, amountSen: amountSen, at: at, toWalletId: toWalletId));

  Future<void> deleteEntry(int entryId) => _write(() => _goals.deleteEntry(entryId));

  Future<int> createAccount(
    SavingsAccountKind kind, {
    String? name,
    required int balanceSen,
    required int recordedOn,
  }) => _write(() => _accounts.create(kind, name: name, balanceSen: balanceSen, recordedOn: recordedOn));

  Future<void> updateAccount(int id, SavingsAccountKind kind, {String? name}) =>
      _write(() => _accounts.update(id, kind, name: name));

  Future<void> recordBalance(int accountId, {required int balanceSen, required int recordedOn}) =>
      _write(() => _accounts.recordBalance(accountId, balanceSen: balanceSen, recordedOn: recordedOn));

  Future<void> deleteBalanceRecord(int recordId) => _write(() => _accounts.deleteRecord(recordId));

  Future<void> deleteAccount(int id) => _write(() => _accounts.delete(id));
}
