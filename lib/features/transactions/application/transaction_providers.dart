import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../data/transaction_repository.dart';
import '../domain/category.dart';
import '../domain/money_transaction.dart';
import '../domain/transaction_type.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);

final categoriesProvider = FutureProvider.autoDispose.family<List<Category>, TransactionType>((ref, type) {
  return ref.watch(transactionRepositoryProvider).categories(type);
});

final monthTransactionsProvider = FutureProvider.autoDispose.family<List<MoneyTransaction>, MonthKey>((
  ref,
  month,
) {
  ref.watch(dataRevisionProvider);
  return ref.watch(transactionRepositoryProvider).inMonth(month);
});

final transactionByIdProvider = FutureProvider.autoDispose.family<MoneyTransaction?, int>((ref, id) {
  return ref.watch(transactionRepositoryProvider).byId(id);
});

/// Write operations. Each successful write bumps [dataRevisionProvider] so
/// every screen showing financial data refreshes.
final transactionActionsProvider = Provider<TransactionActions>((ref) => TransactionActions(ref));

class TransactionActions {
  TransactionActions(this._ref);

  final Ref _ref;

  TransactionRepository get _repo => _ref.read(transactionRepositoryProvider);

  Future<void> create(TransactionDraft draft) async {
    await _repo.insert(draft);
    _ref.read(dataRevisionProvider.notifier).bump();
  }

  Future<void> update(int id, TransactionDraft draft) async {
    await _repo.update(id, draft);
    _ref.read(dataRevisionProvider.notifier).bump();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    _ref.read(dataRevisionProvider.notifier).bump();
  }
}
