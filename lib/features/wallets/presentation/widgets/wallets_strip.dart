import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../settings/application/settings_controller.dart';
import '../../application/wallet_providers.dart';
import '../wallet_visuals.dart';

/// Dashboard section: each active wallet with its balance.
class WalletsStrip extends ConsumerWidget {
  const WalletsStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(walletBalancesProvider).value;
    final hidden = ref.watch(hideBalancesProvider);
    if (balances == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final active = balances.where((b) => !b.wallet.isArchived).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: l10n.walletsTitle,
          action: l10n.manageAction,
          onAction: () => context.push(Routes.wallets),
        ),
        SizedBox(
          // Two lines of text grow with the system font size; the avatar and padding do not.
          height: 76 + 36 * MediaQuery.textScalerOf(context).scale(14) / 14,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: active.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              if (i == active.length) {
                return SizedBox(
                  width: 96,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push(Routes.newWallet),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: theme.colorScheme.primary),
                          const SizedBox(height: 6),
                          Text(
                            l10n.addWallet,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              final b = active[i];
              return SizedBox(
                width: 140,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.push(Routes.editWallet(b.wallet.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WalletAvatar(wallet: b.wallet, size: 32),
                          const Spacer(),
                          Text(
                            b.wallet.label(l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              hidden ? Money.hidden : Money.format(b.balanceSen),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: !hidden && b.balanceSen < 0 ? context.finance.expense : null,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
