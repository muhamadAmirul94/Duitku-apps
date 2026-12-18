import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_controller.dart';
import '../application/wallet_providers.dart';
import '../domain/wallet.dart';
import 'wallet_visuals.dart';

/// Lists wallets with their balances. Active wallets can be reordered;
/// archived ones can be restored.
class WalletsScreen extends ConsumerStatefulWidget {
  const WalletsScreen({super.key});

  @override
  ConsumerState<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends ConsumerState<WalletsScreen> {
  /// Local copy so a drag shows its result immediately.
  List<WalletBalance>? _order;

  Future<void> _onReorder(List<WalletBalance> items, int oldIndex, int newIndex) async {
    final list = [...items];
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    setState(() => _order = list);
    try {
      await ref.read(walletActionsProvider).reorder([for (final w in list) w.wallet.id]);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showMessage(AppLocalizations.of(context).saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final balances = ref.watch(walletBalancesProvider);
    final hidden = ref.watch(hideBalancesProvider);

    final fresh = balances.value?.where((b) => !b.wallet.isArchived).toList();
    if (_order != null && fresh != null && _sameIds(_order!, fresh)) _order = null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.walletsTitle),
        actions: [
          IconButton(
            tooltip: l10n.newTransfer,
            onPressed: () => context.push(Routes.newTransfer),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          IconButton(
            tooltip: l10n.newWallet,
            onPressed: () => context.push(Routes.newWallet),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: balances.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(walletBalancesProvider)),
        data: (all) {
          final active = _order ?? all.where((b) => !b.wallet.isArchived).toList();
          final archived = all.where((b) => b.wallet.isArchived).toList();
          final total = all.fold<int>(0, (s, b) => s + b.balanceSen);
          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            buildDefaultDragHandles: false,
            itemCount: active.length,
            onReorderItem: (o, n) => _onReorder(active, o, n),
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(child: Text(l10n.totalBalance, style: theme.textTheme.titleSmall)),
                        Text(
                          hidden ? Money.hidden : Money.format(total),
                          key: const Key('walletsTotal'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: !hidden && total < 0 ? context.finance.expense : null,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                  child: Text(
                    l10n.reorderHint,
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                  ),
                ),
              ],
            ),
            itemBuilder: (context, i) => _WalletRow(
              key: ValueKey(active[i].wallet.id),
              balance: active[i],
              index: i,
              onTap: () => context.push(Routes.editWallet(active[i].wallet.id)),
            ),
            footer: archived.isEmpty ? null : _ArchivedSection(balances: archived),
          );
        },
      ),
    );
  }

  static bool _sameIds(List<WalletBalance> a, List<WalletBalance> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i].wallet.id == b[i].wallet.id].every((x) => x);
}

class _BalanceText extends ConsumerWidget {
  const _BalanceText(this.sen);

  final int sen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideBalancesProvider);
    return Text(
      hidden ? Money.hidden : Money.format(sen),
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: !hidden && sen < 0 ? context.finance.expense : null,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _WalletRow extends StatelessWidget {
  const _WalletRow({super.key, required this.balance, required this.index, required this.onTap});

  final WalletBalance balance;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wallet = balance.wallet;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.only(left: 16, right: 4),
          leading: WalletAvatar(wallet: wallet, size: 40),
          title: Text(
            wallet.label(l10n),
            style: Theme.of(context).textTheme.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // The kind, unless the name already says it (e.g. "Cash").
          subtitle: wallet.kind.label(l10n) == wallet.label(l10n)
              ? null
              : Text(wallet.kind.label(l10n), maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BalanceText(balance.balanceSen),
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle_rounded, semanticLabel: l10n.reorderHandle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchivedSection extends ConsumerWidget {
  const _ArchivedSection({required this.balances});

  final List<WalletBalance> balances;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
          child: Text(l10n.archivedLabel, style: theme.textTheme.titleMedium),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            l10n.archivedWalletsHint,
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
        ),
        Card(
          child: Column(
            children: [
              for (final b in balances)
                ListTile(
                  onTap: () => context.push(Routes.editWallet(b.wallet.id)),
                  leading: Opacity(opacity: 0.5, child: WalletAvatar(wallet: b.wallet, size: 40)),
                  title: Text(b.wallet.label(l10n), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(ref.watch(hideBalancesProvider) ? Money.hidden : Money.format(b.balanceSen)),
                  trailing: TextButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await ref.read(walletActionsProvider).setArchived(b.wallet.id, archived: false);
                        messenger.showMessage(l10n.walletRestored);
                      } catch (_) {
                        messenger.showMessage(l10n.saveFailed);
                      }
                    },
                    child: Text(l10n.restoreCategory),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
