import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/wallet.dart';

extension WalletKindVisuals on WalletKind {
  IconData get icon => switch (this) {
    WalletKind.cash => Icons.payments_rounded,
    WalletKind.bank => Icons.account_balance_rounded,
    WalletKind.ewallet => Icons.phone_iphone_rounded,
    WalletKind.creditCard => Icons.credit_card_rounded,
    WalletKind.other => Icons.account_balance_wallet_rounded,
  };

  String label(AppLocalizations l10n) => switch (this) {
    WalletKind.cash => l10n.walletKindCash,
    WalletKind.bank => l10n.walletKindBank,
    WalletKind.ewallet => l10n.walletKindEwallet,
    WalletKind.creditCard => l10n.walletKindCreditCard,
    WalletKind.other => l10n.walletKindOther,
  };
}

extension WalletVisuals on Wallet {
  IconData get icon => kind.icon;

  String label(AppLocalizations l10n) {
    if (customName != null) return customName!;
    return switch (systemKey) {
      'cash' => l10n.walletCash,
      _ => systemKey ?? '',
    };
  }
}

class WalletAvatar extends StatelessWidget {
  const WalletAvatar({super.key, required this.wallet, this.size = 44});

  final Wallet wallet;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: wallet.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(wallet.icon, color: wallet.color, size: size * 0.5),
    );
  }
}
