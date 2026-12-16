import 'package:flutter/foundation.dart';

import 'transaction_type.dart';

/// Which transactions to list, for reports and search. Every field narrows
/// the result; null means "any".
@immutable
class TransactionQuery {
  const TransactionQuery({
    this.start,
    this.end,
    this.walletId,
    this.type,
    this.categoryId,
    this.text = '',
    this.textCategoryIds = const {},
    this.textWalletIds = const {},
    this.limit,
  });

  /// Inclusive.
  final DateTime? start;

  /// Exclusive.
  final DateTime? end;
  final int? walletId;
  final TransactionType? type;
  final int? categoryId;

  /// Matched against the note (case-insensitive) and, when it is an amount,
  /// against the exact amount.
  final String text;

  /// Categories and wallets whose displayed name contains [text]. Names of
  /// built-in ones are translated in the app, so they are matched in Dart.
  final Set<int> textCategoryIds;
  final Set<int> textWalletIds;
  final int? limit;

  bool get hasText => text.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is TransactionQuery &&
      other.start == start &&
      other.end == end &&
      other.walletId == walletId &&
      other.type == type &&
      other.categoryId == categoryId &&
      other.text == text &&
      setEquals(other.textCategoryIds, textCategoryIds) &&
      setEquals(other.textWalletIds, textWalletIds) &&
      other.limit == limit;

  @override
  int get hashCode => Object.hash(
    start,
    end,
    walletId,
    type,
    categoryId,
    text,
    Object.hashAllUnordered(textCategoryIds),
    Object.hashAllUnordered(textWalletIds),
    limit,
  );
}
