import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/month_switcher.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../application/budget_providers.dart';
import '../domain/budget.dart';
import 'widgets/budget_visuals.dart';
import 'widgets/overall_budget_card.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  MonthKey? _month;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final cycle = ref.watch(budgetCycleProvider);
    final current = cycle.monthOf(now);
    final month = _month ?? current;
    final statuses = ref.watch(budgetStatusesProvider(month));
    final hasAnyBudget = ref.watch(budgetsProvider).value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.budgetsTitle),
        actions: [
          IconButton(
            tooltip: l10n.addBudget,
            onPressed: () => context.push(Routes.newBudget),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          MonthSwitcher(
            month: month,
            canGoNext: month != current,
            cycle: cycle,
            onChanged: (m) => setState(() => _month = m),
          ),
          Expanded(
            child: statuses.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(budgetStatusesProvider(month))),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          EmptyState(
                            icon: Icons.pie_chart_rounded,
                            title: hasAnyBudget ? l10n.budgetsNoneThisMonth : l10n.budgetsEmptyTitle,
                            message: hasAnyBudget ? null : l10n.budgetsEmptyBody,
                          ),
                          if (!hasAnyBudget)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 48),
                              child: FilledButton.icon(
                                onPressed: () => context.push(Routes.newBudget),
                                icon: const Icon(Icons.add_rounded),
                                label: Text(l10n.addBudget),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }
                return _BudgetList(statuses: items, today: now);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetList extends StatelessWidget {
  const _BudgetList({required this.statuses, required this.today});

  final List<BudgetStatus> statuses;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final overall = statuses.where((s) => s.budget.isOverall).firstOrNull;
    final categories = statuses.where((s) => !s.budget.isOverall).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (overall != null)
          OverallBudgetCard(
            status: overall,
            today: today,
            onTap: () => context.push(Routes.editBudget(overall.budget.id)),
          ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(title: l10n.categoryBudgets),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final s in categories)
                    BudgetTile(status: s, onTap: () => context.push(Routes.editBudget(s.budget.id))),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
