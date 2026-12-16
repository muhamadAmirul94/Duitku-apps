import 'package:material_ui/material_ui.dart';

import 'wallet.dart';

/// Money moved between two of the user's wallets. Transfers change wallet
/// balances but are never income, expenses or budget spending.
@immutable
class Transfer {
  const Transfer({
    required this.id,
    required this.from,
    required this.to,
    required this.amountSen,
    required this.note,
    required this.occurredAt,
  });

  final int id;
  final Wallet from;
  final Wallet to;

  /// Always positive.
  final int amountSen;
  final String? note;
  final DateTime occurredAt;

  /// Effect on [walletId]'s balance: negative when money left it.
  int signedFor(int walletId) => walletId == from.id
      ? -amountSen
      : walletId == to.id
      ? amountSen
      : 0;
}

@immutable
class TransferDraft {
  const TransferDraft({
    required this.fromWalletId,
    required this.toWalletId,
    required this.amountSen,
    required this.occurredAt,
    this.note,
  });

  final int fromWalletId;
  final int toWalletId;
  final int amountSen;
  final DateTime occurredAt;
  final String? note;
}
