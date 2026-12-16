import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/debt_providers.dart';
import '../debt_visuals.dart';

/// Dashboard card: what the user owes and is owed, and the debt-free date.
/// Hidden until a debt that is not settled exists.
class DebtSummaryCard extends ConsumerWidget {
  const DebtSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(debtOverviewProvider).value;
    if (data == null || (data.owing.isEmpty && data.owedToMe.isEmpty)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = data.plan;

    Widget stat(String label, int sen, Color? color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Money.format(sen),
              style: theme.textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        key: const Key('debtSummaryCard'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: l10n.debtsTitle,
                action: l10n.seeAll,
                onAction: () => context.push(Routes.debts),
              ),
              Row(
                children: [
                  stat(l10n.debtsYouOwe, data.totalOwedSen, null),
                  const SizedBox(width: 16),
                  stat(l10n.debtsOwedToYou, data.totalOwedToMeSen, context.finance.income),
                ],
              ),
              if (plan != null && plan.finished) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.flag_rounded, size: 18, color: context.finance.income),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.debtFreeBy(monthLabel(context, data.monthAt(plan.months - 1))),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
