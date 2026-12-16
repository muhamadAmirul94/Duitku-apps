import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/savings_providers.dart';
import '../savings_visuals.dart';

/// Dashboard card: the nearest goals and long-term savings. Hidden until the
/// user has an open goal or a tracked account.
class SavingsSummaryCard extends ConsumerWidget {
  const SavingsSummaryCard({super.key});

  static const _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(savingsOverviewProvider).value;
    if (data == null || (data.active.isEmpty && data.accounts.isEmpty)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        key: const Key('savingsSummaryCard'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: l10n.savingsTitle,
                action: l10n.seeAll,
                onAction: () => context.push(Routes.savings),
              ),
              for (final g in data.active.take(_shown))
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => context.push(Routes.goal(g.goal.id)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SavingsAvatar(icon: g.goal.kind.icon, color: g.goal.kind.color, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      g.goal.name,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${g.percent}%',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: g.goal.kind.color,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              GoalProgressBar(fraction: g.fraction, color: g.goal.kind.color, height: 6),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (data.active.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.goalSavedOf(Money.format(data.activeSavedSen), Money.format(data.activeTargetSen)),
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
              ],
              if (data.accounts.isNotEmpty) ...[
                if (data.active.isNotEmpty) const Divider(height: 24),
                Row(
                  children: [
                    Icon(Icons.account_balance_rounded, size: 18, color: context.finance.subtleText),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l10n.longTermSavings, style: theme.textTheme.bodyMedium)),
                    Text(
                      Money.format(data.accountsTotalSen),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
