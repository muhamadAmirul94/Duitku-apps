import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/wallet.dart';
import '../wallet_visuals.dart';

/// A row of choice chips for picking one wallet.
class WalletPicker extends StatelessWidget {
  const WalletPicker({
    super.key,
    required this.wallets,
    required this.selected,
    required this.onSelected,
    this.disabled,
  });

  final List<Wallet> wallets;
  final Wallet? selected;
  final ValueChanged<Wallet> onSelected;

  /// A wallet shown but not selectable (the other side of a transfer).
  final Wallet? disabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final w in wallets)
          ChoiceChip(
            avatar: Icon(w.icon, size: 18, color: w == selected ? Colors.white : w.color),
            label: Text(w.label(l10n)),
            selected: w == selected,
            showCheckmark: false,
            selectedColor: w.color,
            labelStyle: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontWeight: FontWeight.w600,
              color: w == selected ? Colors.white : theme.colorScheme.onSurface,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: w == disabled ? null : (_) => onSelected(w),
          ),
      ],
    );
  }
}
