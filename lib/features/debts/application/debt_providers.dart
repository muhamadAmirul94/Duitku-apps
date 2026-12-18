import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../bills/data/bill_repository.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../wallets/data/wallet_repository.dart';
import '../../wallets/domain/transfer.dart';
import '../../wallets/domain/wallet.dart';
import '../data/debt_repository.dart';
import '../domain/advice.dart';
import '../domain/debt.dart';
import '../domain/debt_reminders.dart';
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
  late final List<DebtStatus> owing = _sorted(all.where((s) => !s.debt.isLent && s.isOpen));

  late final List<DebtStatus> owedToMe = _sorted(all.where((s) => s.debt.isLent && s.isOpen));

  late final List<DebtStatus> settled = all.where((s) => s.isSettled && !s.debt.isArchived).toList();

  late final List<DebtStatus> archived = all.where((s) => s.debt.isArchived).toList();

  /// Debts with a missed payment, the oldest miss first.
  late final List<DebtStatus> overdue = owing.where((s) => s.due?.isOverdue ?? false).toList()
    ..sort((a, b) => a.due!.overdueSince!.compareTo(b.due!.overdueSince!));

  /// Debts with a payment due within [upcomingDays] (not overdue ones), soonest first.
  late final List<DebtStatus> upcoming = owing.where((s) {
    final d = s.due;
    return d != null && !d.isOverdue && d.daysUntilNext <= upcomingDays;
  }).toList()..sort((a, b) => a.due!.nextDue.compareTo(b.due!.nextDue));

  static const int upcomingDays = 14;

  /// Repaid across open debts the user owes, against what they owed when tracking began.
  int get totalRepaidSen => owing.fold(0, (sum, s) => sum + s.repaidSen);

  int get totalOriginalSen => owing.fold(0, (sum, s) => sum + (s.debt.originalSen ?? s.outstandingSen));

  /// Share of the original debt repaid, 0-100 (integer maths).
  int get progressPercent {
    final original = totalOriginalSen;
    if (original <= 0) return 0;
    return (totalRepaidSen * 100 ~/ original).clamp(0, 100);
  }

  int get totalOwedSen => owing.fold(0, (sum, s) => sum + s.outstandingSen);

  int get totalOwedToMeSen => owedToMe.fold(0, (sum, s) => sum + s.outstandingSen);

  /// Monthly commitments across the debts the user still owes (weekly, quarterly and yearly
  /// payments as their monthly equivalent).
  int get monthlyPaymentsSen =>
      owing.where((s) => s.outstandingSen > 0).fold(0, (sum, s) => sum + (s.debt.monthlyPaymentSen ?? 0));

  /// Debts with a balance but no monthly payment, which the plan cannot include.
  List<DebtStatus> get unplanned =>
      owing.where((s) => s.outstandingSen > 0 && PlanDebt.fromStatus(s) == null).toList();

  late final List<PlanDebt> planDebts = [for (final s in owing) ?PlanDebt.fromStatus(s)];

  /// The saved plan, or null when there is nothing to plan.
  late final PayoffResult? plan = planDebts.isEmpty
      ? null
      : PayoffPlanner.simulate(planDebts, strategy: strategy, extraSen: extraSen);

  /// Every strategy for the saved extra amount, or null when there is nothing to plan.
  late final PlanComparison? comparison = planDebts.isEmpty ? null : PlanComparison.of(planDebts, extraSen);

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
/// Repaid on the debts the user owes in each of the last six months, oldest first.
final repaidByMonthProvider = FutureProvider.autoDispose<List<(MonthKey, int)>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(debtRepositoryProvider).repaidByMonth(ref.watch(clockProvider)());
});

/// The user's debt reminder choices.
final debtReminderSettingsProvider = FutureProvider.autoDispose<DebtReminderSettings>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(debtRepositoryProvider).reminderSettings();
});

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

  Future<void> saveReminderSettings(DebtReminderSettings settings) =>
      _write(() => _repo.saveReminderSettings(settings));

  Future<void> savePlan(PayoffStrategy strategy, int extraSen) =>
      _write(() => _repo.savePlanSettings(strategy, extraSen));

  Future<void> setArchived(int id, bool archived) => _write(() => _repo.setArchived(id, archived));

  Future<void> setExtraAllowed(int id, bool allowed) => _write(() => _repo.setExtraAllowed(id, allowed));

  Future<void> setPriorities(List<int> ids) => _write(() => _repo.setPriorities(ids));
}

/// Money the user could pay debts from now, and bills (not linked to a debt) due soon.
@immutable
class FundsSnapshot {
  const FundsSnapshot({required this.availableSen, required this.essentialsSen});

  /// Active cash, bank and e-wallet balances (credit cards are not money to pay with).
  final int availableSen;

  /// Expense bills not linked to a debt due within [RepaymentAdvisor.horizonDays].
  final int essentialsSen;
}

final fundsSnapshotProvider = FutureProvider.autoDispose<FundsSnapshot>((ref) async {
  ref.watch(dataRevisionProvider);
  final db = ref.watch(databaseProvider);
  final now = ref.watch(clockProvider)();
  final wallets = await WalletRepository(db).balances();
  final available = wallets
      .where((b) => !b.wallet.isArchived && b.wallet.kind != WalletKind.creditCard)
      .fold(0, (sum, b) => sum + b.balanceSen);
  final horizon = AppDates.startOfDay(now).add(const Duration(days: RepaymentAdvisor.horizonDays + 1));
  final bills = await BillRepository(db).all();
  final essentials = bills
      .where((b) => b.isActive && !b.isIncome && b.debtId == null && b.nextDue.isBefore(horizon))
      .fold(0, (sum, b) => sum + b.amountSen);
  return FundsSnapshot(availableSen: available, essentialsSen: essentials);
});

/// Today's repayment recommendations for the saved plan.
final repaymentAdviceProvider = FutureProvider.autoDispose<RepaymentAdvice>((ref) async {
  final overview = await ref.watch(debtOverviewProvider.future);
  final funds = await ref.watch(fundsSnapshotProvider.future);
  return RepaymentAdvisor.advise(
    debts: overview.all,
    strategy: overview.strategy,
    extraSen: overview.extraSen,
    availableSen: funds.availableSen,
    essentialsSen: funds.essentialsSen,
    today: overview.today,
  );
});
