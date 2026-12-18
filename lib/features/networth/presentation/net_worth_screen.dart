import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../savings/presentation/savings_visuals.dart';
import '../../settings/application/settings_controller.dart';
import '../application/net_worth_providers.dart';
import '../domain/asset.dart';
import 'asset_visuals.dart';
import 'net_worth_chart.dart';

/// Net worth now and over time, what it is made of, and the assets and liabilities behind it.
class NetWorthScreen extends ConsumerWidget {
  const NetWorthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final overview = ref.watch(netWorthProvider);
    final hidden = ref.watch(hideBalancesProvider);
    String money(int sen, {bool sign = false}) =>
        hidden ? Money.hidden : Money.format(sen, showPlusSign: sign);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.netWorthTitle)),
      body: overview.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(netWorthProvider)),
        data: (o) {
          final n = o.now;
          final change = o.changeSinceLastMonthSen;
          Widget line(String label, int sen, {Key? key}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(child: Text(label)),
                const SizedBox(width: 12),
                Text(
                  money(sen),
                  key: key,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.netWorthTitle,
                        style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          money(n.netSen),
                          key: const Key('netWorthTotal'),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: n.netSen < 0 ? context.finance.expense : null,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (change != null && !hidden)
                        Text(
                          l10n.netWorthChange(money(change, sign: true)),
                          key: const Key('netWorthChange'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: change >= 0 ? context.finance.income : context.finance.expense,
                          ),
                        ),
                      if (!hidden && o.history.length > 1) ...[
                        const SizedBox(height: 16),
                        Text(l10n.netWorthHistory, style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        NetWorthChart(points: o.history),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.netWorthOwn, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      line(l10n.netWorthWallets, n.walletsSen),
                      line(l10n.netWorthSavings, n.savingsSen),
                      line(l10n.netWorthAssets, n.assetsSen),
                      if (n.owedToYouSen > 0) line(l10n.netWorthOwedToYou, n.owedToYouSen),
                      const Divider(height: 20),
                      Text(l10n.netWorthOwe, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      if (n.creditCardsSen > 0) line(l10n.netWorthCards, n.creditCardsSen),
                      line(l10n.netWorthDebts, n.debtsSen),
                      line(l10n.netWorthLiabilities, n.liabilitiesSen),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: l10n.netWorthAssets,
                action: l10n.netWorthAddAsset,
                onAction: () => context.push(Routes.newAsset()),
              ),
              _AssetList(items: o.activeAssets, empty: l10n.netWorthNoAssets, money: money),
              const SizedBox(height: 24),
              SectionHeader(
                title: l10n.netWorthLiabilities,
                action: l10n.netWorthAddLiability,
                onAction: () => context.push(Routes.newAsset(liability: true)),
              ),
              _AssetList(items: o.activeLiabilities, empty: l10n.netWorthNoLiabilities, money: money),
              if (o.archived.isNotEmpty) ...[
                const SizedBox(height: 24),
                SectionHeader(title: l10n.netWorthClosed),
                _AssetList(items: o.archived, empty: '', money: money),
              ],
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 18, color: context.finance.subtleText),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.netWorthHowBody,
                      style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AssetList extends StatelessWidget {
  const _AssetList({required this.items, required this.empty, required this.money});

  final List<AssetStatus> items;
  final String empty;
  final String Function(int sen, {bool sign}) money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(empty, style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText)),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            for (final s in items)
              ListTile(
                key: Key('assetTile_${s.asset.id}'),
                leading: SavingsAvatar(icon: s.asset.kind.icon, color: s.asset.kind.color),
                title: Text(s.asset.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [
                    s.asset.kind.label(l10n),
                    if (s.latest != null) dayLabel(context, s.latest!.recordedOn),
                  ].join(' · '),
                ),
                trailing: Text(
                  money(s.valueSen),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                onTap: () => context.push(Routes.asset(s.asset.id)),
              ),
          ],
        ),
      ),
    );
  }
}
