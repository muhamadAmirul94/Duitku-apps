import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/budget_providers.dart';
import '../../domain/budget.dart';
import 'budget_visuals.dart';

/// Dashboard card: this month's overall budget and the categories closest
/// to their limits, or an invitation to create a budget.
class BudgetSummaryCard extends ConsumerWidget {
  const BudgetSummaryCard({super.key});

  static const _maxCategories = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statuses = ref.watch(currentBudgetStatusesProvider).value;
    if (statuses == null) return const SizedBox.shrink();
    if (statuses.isEmpty) return const _BudgetCta();

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final overall = statuses.where((s) => s.budget.isOverall).firstOrNull;
    final categories = statuses.where((s) => !s.budget.isOverall).toList()
      ..sort((a, b) => b.percentUsed.compareTo(a.percentUsed));

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: l10n.budgetThisMonth,
              action: l10n.seeAll,
              onAction: () => context.go(Routes.budgets),
            ),
            if (overall != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      budgetRemainingText(l10n, overall),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: overall.remainingSen < 0 ? context.finance.expense : null,
                      ),
                    ),
                  ),
                  Text(
                    l10n.percentUsed(overall.percentUsed),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: overall.level.color(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              BudgetProgressBar(status: overall, height: 10),
              const SizedBox(height: 6),
              Text(
                l10n.budgetSpentOf(Money.format(overall.spentSen), Money.format(overall.limitSen)),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
              if (categories.isNotEmpty) const Divider(height: 24),
            ],
            for (final s in categories.take(_maxCategories))
              BudgetTile(status: s, onTap: () => context.push(Routes.editBudget(s.budget.id))),
          ],
        ),
      ),
    );
  }
}

class _BudgetCta extends StatelessWidget {
  const _BudgetCta();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.newBudget),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.pie_chart_rounded, color: theme.colorScheme.onPrimaryContainer),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.dashboardBudgetCta, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      l10n.dashboardBudgetCtaBody,
                      style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

/// The budget alert to show after an expense in [categoryId] is saved for
/// [month], or null when the related budgets are on track. A category
/// budget takes priority over the overall budget; "over" over "warning".
BudgetStatus? budgetAlertFor(List<BudgetStatus> statuses, int categoryId) {
  final relevant =
      statuses
          .where(
            (s) =>
                (s.budget.isOverall || s.budget.category!.id == categoryId) && s.level != BudgetLevel.onTrack,
          )
          .toList()
        ..sort((a, b) {
          final level = b.level.index.compareTo(a.level.index);
          if (level != 0) return level;
          return (a.budget.isOverall ? 1 : 0).compareTo(b.budget.isOverall ? 1 : 0);
        });
  return relevant.firstOrNull;
}
