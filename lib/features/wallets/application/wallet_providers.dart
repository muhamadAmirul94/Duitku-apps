import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../../transactions/application/transaction_providers.dart';
import '../../transactions/domain/money_transaction.dart';
import '../data/transfer_repository.dart';
import '../data/wallet_repository.dart';
import '../domain/transfer.dart';
import '../domain/wallet.dart';

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepository(ref.watch(databaseProvider)),
);

final transferRepositoryProvider = Provider<TransferRepository>(
  (ref) => TransferRepository(ref.watch(databaseProvider)),
);

/// Active wallets in the user's order, for pickers.
final walletsProvider = FutureProvider.autoDispose<List<Wallet>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(walletRepositoryProvider).active();
});

/// Every wallet with its balance, active ones first.
final walletBalancesProvider = FutureProvider.autoDispose<List<WalletBalance>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(walletRepositoryProvider).balances();
});

/// Read once when a form opens; not refreshed on writes so a delete does
/// not swap the closing form for an error state.
final walletByIdProvider = FutureProvider.autoDispose.family<Wallet?, int>((ref, id) {
  return ref.watch(walletRepositoryProvider).byId(id);
});

final transferByIdProvider = FutureProvider.autoDispose.family<Transfer?, int>((ref, id) {
  return ref.watch(transferRepositoryProvider).byId(id);
});

/// A month of transactions and transfers, optionally for one wallet.
class MonthLedger {
  const MonthLedger({required this.transactions, required this.transfers});

  final List<MoneyTransaction> transactions;
  final List<Transfer> transfers;

  bool get isEmpty => transactions.isEmpty && transfers.isEmpty;
}

typedef LedgerQuery = ({MonthKey month, int? walletId});

final monthLedgerProvider = FutureProvider.autoDispose.family<MonthLedger, LedgerQuery>((ref, query) async {
  ref.watch(dataRevisionProvider);
  final (transactions, transfers) = await (
    ref.watch(transactionRepositoryProvider).inMonth(query.month, walletId: query.walletId),
    ref.watch(transferRepositoryProvider).inMonth(query.month, walletId: query.walletId),
  ).wait;
  return MonthLedger(transactions: transactions, transfers: transfers);
});

final walletActionsProvider = Provider<WalletActions>((ref) => WalletActions(ref));

/// Wallet and transfer writes. Each one bumps [dataRevisionProvider] so
/// balances, lists and the dashboard refresh.
class WalletActions {
  WalletActions(this._ref);

  final Ref _ref;

  WalletRepository get _wallets => _ref.read(walletRepositoryProvider);

  TransferRepository get _transfers => _ref.read(transferRepositoryProvider);

  Future<T> _write<T>(Future<T> Function() op) async {
    final result = await op();
    _ref.read(dataRevisionProvider.notifier).bump();
    return result;
  }

  Future<int> create(WalletDraft draft) => _write(() => _wallets.create(draft));

  Future<void> update(int id, WalletDraft draft) => _write(() => _wallets.update(id, draft));

  Future<void> resetName(int id) => _write(() => _wallets.resetName(id));

  Future<void> reorder(List<int> orderedIds) => _write(() => _wallets.reorder(orderedIds));

  Future<void> setArchived(int id, {required bool archived}) =>
      _write(() => _wallets.setArchived(id, archived: archived));

  Future<void> delete(int id) => _write(() => _wallets.delete(id));

  Future<int> createTransfer(TransferDraft draft) => _write(() => _transfers.insert(draft));

  Future<void> updateTransfer(int id, TransferDraft draft) => _write(() => _transfers.update(id, draft));

  Future<void> deleteTransfer(int id) => _write(() => _transfers.delete(id));
}
