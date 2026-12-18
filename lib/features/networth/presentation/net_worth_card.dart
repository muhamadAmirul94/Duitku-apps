import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_controller.dart';
import '../application/net_worth_providers.dart';

/// Home card: net worth today, what makes it up and the change since last month.
class NetWorthCard extends ConsumerWidget {
  const NetWorthCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(netWorthProvider).value;
    // Nothing recorded yet: nothing to show.
    if (overview == null || (overview.now.ownSen == 0 && overview.now.oweSen == 0)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    final n = overview.now;
    final change = overview.changeSinceLastMonthSen;
    String money(int sen, {bool sign = false}) =>
        hidden ? Money.hidden : Money.format(sen, showPlusSign: sign);

    Widget figure(String label, int sen, Color? color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              money(sen),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        key: const Key('netWorthCard'),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(Routes.netWorth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: SectionHeader(
                    title: l10n.netWorthTitle,
                    action: l10n.seeAll,
                    onAction: () => context.push(Routes.netWorth),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    money(n.netSen),
                    key: const Key('homeNetWorth'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: n.netSen < 0 ? context.finance.expense : null,
                    ),
                  ),
                ),
                if (change != null && !hidden)
                  Text(
                    l10n.netWorthChange(money(change, sign: true)),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: change >= 0 ? context.finance.income : context.finance.expense,
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    figure(l10n.netWorthOwn, n.ownSen, null),
                    const SizedBox(width: 12),
                    figure(l10n.netWorthOwe, n.oweSen, n.oweSen > 0 ? context.finance.expense : null),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
