import 'package:material_ui/material_ui.dart';

import '../../wallets/domain/wallet.dart';
import 'category.dart';
import 'transaction_type.dart';

/// A single income or expense record. [amountSen] is always positive;
/// the sign comes from [type].
@immutable
class MoneyTransaction {
  const MoneyTransaction({
    required this.id,
    required this.type,
    required this.amountSen,
    required this.category,
    required this.wallet,
    required this.note,
    required this.occurredAt,
    this.receiptCount = 0,
  });

  final int id;
  final TransactionType type;
  final int amountSen;
  final Category category;
  final Wallet wallet;
  final String? note;
  final DateTime occurredAt;

  /// Receipt photos attached (Phase 8).
  final int receiptCount;

  /// Amount with sign applied: positive for income, negative for expense.
  int get signedSen => type == TransactionType.income ? amountSen : -amountSen;
}

/// Data needed to create or update a transaction.
@immutable
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.amountSen,
    required this.categoryId,
    required this.walletId,
    required this.occurredAt,
    this.note,
  });

  final TransactionType type;
  final int amountSen;
  final int categoryId;
  final int walletId;
  final DateTime occurredAt;
  final String? note;
}
