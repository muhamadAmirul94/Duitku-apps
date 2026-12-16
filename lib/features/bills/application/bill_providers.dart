import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../transactions/domain/money_transaction.dart';
import '../data/bill_repository.dart';
import '../domain/bill.dart';

final billRepositoryProvider = Provider<BillRepository>((ref) => BillRepository(ref.watch(databaseProvider)));

/// Bills split by state, each list ordered by next due date.
class BillOverview {
  const BillOverview({required this.today, required this.active, required this.paused});

  final DateTime today;
  final List<Bill> active;
  final List<Bill> paused;

  bool get isEmpty => active.isEmpty && paused.isEmpty;

  List<Bill> get attention => active.where((b) => b.timing(today).needsAttention).toList();

  List<Bill> get later => active.where((b) => !b.timing(today).needsAttention).toList();

  /// Expense bills still to pay in [today]'s month (overdue ones included),
  /// counting only each bill's next occurrence.
  int get dueThisMonthSen => active
      .where((b) => !b.isIncome)
      .where((b) {
        final due = b.nextDue;
        return due.isBefore(AppDates.endOfMonth(AppDates.monthOf(today)));
      })
      .fold(0, (sum, b) => sum + b.amountSen);
}

final billOverviewProvider = FutureProvider.autoDispose<BillOverview>((ref) async {
  ref.watch(dataRevisionProvider);
  final today = AppDates.startOfDay(ref.watch(clockProvider)());
  final bills = await ref.watch(billRepositoryProvider).all();
  int byDue(Bill a, Bill b) {
    final c = a.nextDue.compareTo(b.nextDue);
    return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  return BillOverview(
    today: today,
    active: bills.where((b) => b.isActive).toList()..sort(byDue),
    paused: bills.where((b) => !b.isActive).toList()..sort(byDue),
  );
});

/// Read once when a form opens; not refreshed on writes so a delete does
/// not swap the closing form for an error state.
final billByIdProvider = FutureProvider.autoDispose.family<Bill?, int>((ref, id) {
  return ref.watch(billRepositoryProvider).byId(id);
});

final billPaymentsProvider = FutureProvider.autoDispose.family<List<MoneyTransaction>, int>((ref, id) {
  ref.watch(dataRevisionProvider);
  return ref.watch(billRepositoryProvider).payments(id);
});

final billActionsProvider = Provider<BillActions>((ref) => BillActions(ref));

/// Bill writes. Each one bumps [dataRevisionProvider], which refreshes the
/// screens and re-plans reminders.
class BillActions {
  BillActions(this._ref);

  final Ref _ref;

  BillRepository get _repo => _ref.read(billRepositoryProvider);

  Future<T> _write<T>(Future<T> Function() op) async {
    final result = await op();
    _ref.read(dataRevisionProvider.notifier).bump();
    return result;
  }

  Future<int> create(BillDraft draft) => _write(() => _repo.create(draft));

  Future<void> update(int id, BillDraft draft) => _write(() => _repo.update(id, draft));

  Future<void> delete(int id) => _write(() => _repo.delete(id));

  Future<void> setActive(int id, {required bool active}) => _write(() => _repo.setActive(id, active: active));

  Future<int> pay(int id, {required int amountSen, required int walletId, required DateTime paidAt}) =>
      _write(() => _repo.pay(id, amountSen: amountSen, walletId: walletId, paidAt: paidAt));

  Future<void> skip(int id) => _write(() => _repo.skip(id));
}
