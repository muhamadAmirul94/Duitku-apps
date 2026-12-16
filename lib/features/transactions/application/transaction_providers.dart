import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../receipts/application/receipt_providers.dart';
import '../data/transaction_repository.dart';
import '../domain/money_transaction.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);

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

  /// Returns the new transaction's id.
  Future<int> create(TransactionDraft draft) async {
    final id = await _repo.insert(draft);
    _ref.read(dataRevisionProvider.notifier).bump();
    return id;
  }

  Future<void> update(int id, TransactionDraft draft) async {
    await _repo.update(id, draft);
    _ref.read(dataRevisionProvider.notifier).bump();
  }

  /// Deletes the transaction and its receipt images.
  Future<void> delete(int id) async {
    final receipts = await _ref.read(receiptRepositoryProvider).fileNamesFor(id);
    await _repo.delete(id);
    _ref.read(receiptFilesProvider).deleteAll(receipts);
    _ref.read(dataRevisionProvider.notifier).bump();
  }
}
