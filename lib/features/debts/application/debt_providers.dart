import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../wallets/domain/transfer.dart';
import '../data/debt_repository.dart';
import '../domain/debt.dart';
import '../domain/payoff.dart';

final debtRepositoryProvider = Provider<DebtRepository>((ref) => DebtRepository(ref.watch(databaseProvider)));

/// Every debt, grouped, with the payoff plan for the debts the user owes.
class DebtOverview {
  DebtOverview({required this.today, required this.all, required this.strategy, required this.extraSen});

  final DateTime today;
  final List<DebtStatus> all;
  final PayoffStrategy strategy;
  final int extraSen;

  bool get isEmpty => all.isEmpty;

  /// Debts the user owes that are not settled. Cards that follow a wallet
  /// stay here even at zero.
  late final List<DebtStatus> owing = _sorted(all.where((s) => !s.debt.isLent && !s.isSettled));

  late final List<DebtStatus> owedToMe = _sorted(all.where((s) => s.debt.isLent && !s.isSettled));

  late final List<DebtStatus> settled = all.where((s) => s.isSettled).toList();

  int get totalOwedSen => owing.fold(0, (sum, s) => sum + s.outstandingSen);

  int get totalOwedToMeSen => owedToMe.fold(0, (sum, s) => sum + s.outstandingSen);

  /// Monthly payments planned across the debts the user still owes.
  int get monthlyPaymentsSen =>
      owing.where((s) => s.outstandingSen > 0).fold(0, (sum, s) => sum + (s.debt.paymentSen ?? 0));

  /// Debts with a balance but no monthly payment, which the plan cannot include.
  List<DebtStatus> get unplanned =>
      owing.where((s) => s.outstandingSen > 0 && PlanDebt.fromStatus(s) == null).toList();

  late final List<PlanDebt> planDebts = [for (final s in owing) ?PlanDebt.fromStatus(s)];

  /// The saved plan, or null when there is nothing to plan.
  late final PayoffResult? plan = planDebts.isEmpty
      ? null
      : PayoffPlanner.simulate(planDebts, strategy: strategy, extraSen: extraSen);

  /// The month of [monthIndex] months from now (0 = this month).
  MonthKey monthAt(int monthIndex) => AppDates.addMonths(AppDates.monthOf(today), monthIndex);

  static List<DebtStatus> _sorted(Iterable<DebtStatus> items) =>
      items.toList()..sort((a, b) => b.outstandingSen.compareTo(a.outstandingSen));
}

final debtOverviewProvider = FutureProvider.autoDispose<DebtOverview>((ref) async {
  ref.watch(dataRevisionProvider);
  final now = ref.watch(clockProvider)();
  final repo = ref.watch(debtRepositoryProvider);
  final statuses = await repo.statuses(now);
  final (strategy, extra) = await repo.planSettings();
  return DebtOverview(today: AppDates.startOfDay(now), all: statuses, strategy: strategy, extraSen: extra);
});

/// A debt with its current balance, refreshed after every change.
final debtStatusProvider = FutureProvider.autoDispose.family<DebtStatus?, int>((ref, id) {
  ref.watch(dataRevisionProvider);
  return ref.watch(debtRepositoryProvider).statusById(id, ref.watch(clockProvider)());
});

/// Read once when the edit form opens; not refreshed on writes.
final debtByIdProvider = FutureProvider.autoDispose.family<Debt?, int>((ref, id) {
  return ref.watch(debtRepositoryProvider).byId(id);
});

final debtPaymentsProvider = FutureProvider.autoDispose.family<List<MoneyTransaction>, int>((ref, id) {
  ref.watch(dataRevisionProvider);
  return ref.watch(debtRepositoryProvider).payments(id);
});

final cardPaymentsProvider = FutureProvider.autoDispose.family<List<Transfer>, int>((ref, walletId) {
  ref.watch(dataRevisionProvider);
  return ref.watch(debtRepositoryProvider).cardPayments(walletId);
});

final debtActionsProvider = Provider<DebtActions>((ref) => DebtActions(ref));

/// Debt writes. Each one bumps [dataRevisionProvider], which refreshes the
/// screens and re-plans reminders.
class DebtActions {
  DebtActions(this._ref);

  final Ref _ref;

  DebtRepository get _repo => _ref.read(debtRepositoryProvider);

  Future<T> _write<T>(Future<T> Function() op) async {
    final result = await op();
    _ref.read(dataRevisionProvider.notifier).bump();
    return result;
  }

  Future<int> create(DebtDraft draft, {LoanRecord? record}) =>
      _write(() => _repo.create(draft, record: record));

  Future<void> update(int id, DebtDraft draft) => _write(() => _repo.update(id, draft));

  Future<void> updateBalance(int id, int balanceSen) => _write(() => _repo.updateBalance(id, balanceSen));

  Future<void> delete(int id) => _write(() => _repo.delete(id));

  Future<int> pay(int id, {required int amountSen, required int walletId, required DateTime paidAt}) =>
      _write(() => _repo.pay(id, amountSen: amountSen, walletId: walletId, paidAt: paidAt));

  Future<int> createReminder(int id) =>
      _write(() => _repo.createReminder(id, now: _ref.read(clockProvider)()));

  Future<void> savePlan(PayoffStrategy strategy, int extraSen) =>
      _write(() => _repo.savePlanSettings(strategy, extraSen));
}
