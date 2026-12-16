import 'package:material_ui/material_ui.dart';

/// What kind of account a wallet represents. Stored as [dbValue].
enum WalletKind {
  cash('cash'),
  bank('bank'),
  ewallet('ewallet'),
  creditCard('credit_card'),
  other('other');

  const WalletKind(this.dbValue);

  final String dbValue;

  /// Credit cards usually carry money owed, so their opening balance is
  /// entered as an amount owed and stored as a negative balance.
  bool get isLiability => this == WalletKind.creditCard;

  static WalletKind fromDb(String value) =>
      WalletKind.values.firstWhere((k) => k.dbValue == value, orElse: () => WalletKind.other);
}

/// A place money is kept: cash, a bank account, an e-wallet or a credit card.
/// Balances are entered and updated manually; nothing connects to a bank.
@immutable
class Wallet {
  const Wallet({
    required this.id,
    required this.kind,
    required this.systemKey,
    required this.customName,
    required this.color,
    required this.openingBalanceSen,
    this.sortOrder = 0,
    this.isArchived = false,
  });

  static const int maxNameLength = 30;

  final int id;
  final WalletKind kind;

  /// Set for the built-in Cash wallet; its name is translated from this key
  /// unless [customName] overrides it.
  final String? systemKey;
  final String? customName;
  final Color color;

  /// Balance before the first recorded transaction. Negative for money owed.
  final int openingBalanceSen;
  final int sortOrder;
  final bool isArchived;

  bool get isSystem => systemKey != null;

  bool get isRenamed => isSystem && customName != null;

  factory Wallet.fromRow(Map<String, Object?> row) => Wallet(
    id: row['id'] as int,
    kind: WalletKind.fromDb(row['kind'] as String),
    systemKey: row['system_key'] as String?,
    customName: row['name'] as String?,
    color: Color(row['color'] as int),
    openingBalanceSen: row['opening_balance_sen'] as int,
    sortOrder: row['sort_order'] as int,
    isArchived: (row['is_archived'] as int) == 1,
  );

  @override
  bool operator ==(Object other) => other is Wallet && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Values for creating or editing a wallet.
@immutable
class WalletDraft {
  const WalletDraft({
    required this.kind,
    required this.name,
    required this.colorValue,
    required this.openingBalanceSen,
  });

  /// Null keeps the built-in Cash wallet's translated name. Required for
  /// every other wallet.
  final String? name;
  final WalletKind kind;
  final int colorValue;
  final int openingBalanceSen;
}

/// A wallet with its current balance:
/// opening balance + income - expenses + transfers in - transfers out.
@immutable
class WalletBalance {
  const WalletBalance({required this.wallet, required this.balanceSen});

  final Wallet wallet;
  final int balanceSen;
}
