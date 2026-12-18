import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../budgets/data/budget_repository.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../reports/application/report_providers.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../application/insight_providers.dart';
import '../domain/insights.dart';

/// One insight with its explanation and actions. Used on Home and on the Insights screen.
class InsightTile extends ConsumerWidget {
  const InsightTile({super.key, required this.insight});

  /// Small buttons: the app's full-width button style is for forms.
  static const _compact = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(0, 40)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
    textStyle: WidgetStatePropertyAll(
      TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
    ),
  );

  final Insight insight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final categories = ref.watch(allCategoriesProvider).value ?? const <Category>[];
    Category? category(int? id) => categories.where((c) => c.id == id).firstOrNull;

    final (IconData icon, Color color, String title, String body, List<Widget> actions) = switch (insight) {
      final UnusualSpending u => (
        Icons.trending_up_rounded,
        theme.colorScheme.error,
        u.categoryId == null
            ? l10n.insightUnusualAllTitle
            : l10n.insightUnusualTitle(category(u.categoryId)?.label(l10n) ?? ''),
        l10n.insightUnusualBody(Money.format(u.spentSen), Money.format(u.usualSen), u.percentAbove),
        [
          TextButton(
            style: _compact,
            key: Key('insightDetails_${u.id}'),
            onPressed: () => u.categoryId == null
                ? context.go(Routes.reports)
                : context.push(Routes.categoryReport(u.categoryId!)),
            child: Text(l10n.insightSeeDetails),
          ),
        ],
      ),
      final RecurringPayment r when r.looksMissed => (
        Icons.event_busy_rounded,
        context.finance.warning,
        l10n.insightMissedTitle(r.name),
        l10n.insightMissedBody(Money.format(r.amountSen), r.usualDay),
        [
          TextButton(
            style: _compact,
            onPressed: () => context.push('${Routes.newTransaction}?type=expense'),
            child: Text(l10n.insightRecordPayment),
          ),
          FilledButton.tonal(
            style: _compact,
            key: Key('insightAddBill_${r.id}'),
            onPressed: () => _addBill(context, ref, r),
            child: Text(l10n.insightAddAsBill),
          ),
        ],
      ),
      final RecurringPayment r => (
        Icons.event_repeat_rounded,
        theme.colorScheme.primary,
        l10n.insightRecurringTitle(r.name),
        l10n.insightRecurringBody(Money.format(r.amountSen), r.months, r.usualDay),
        [
          FilledButton.tonal(
            style: _compact,
            key: Key('insightAddBill_${r.id}'),
            onPressed: () => _addBill(context, ref, r),
            child: Text(l10n.insightAddAsBill),
          ),
        ],
      ),
      final BudgetSuggestion b => (
        Icons.pie_chart_outline_rounded,
        theme.colorScheme.secondary,
        l10n.insightBudgetTitle(category(b.categoryId)?.label(l10n) ?? ''),
        l10n.insightBudgetBody(Money.format(b.averageSen), Money.format(b.suggestedSen)),
        [
          FilledButton.tonal(
            style: _compact,
            key: Key('insightSetBudget_${b.id}'),
            onPressed: () => _setBudget(context, ref, b, category(b.categoryId)?.label(l10n) ?? ''),
            child: Text(l10n.insightSetBudget),
          ),
        ],
      ),
    };

    return Padding(
      key: Key('insight_${insight.id}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          title,
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    IconButton(
                      key: Key('insightDismiss_${insight.id}'),
                      tooltip: l10n.insightDismiss,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => _dismiss(context, ref),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(body, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 4, children: actions),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _dismiss(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(insightActionsProvider).dismiss(insight);
      messenger.showMessage(l10n.insightDismissed);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _addBill(BuildContext context, WidgetRef ref, RecurringPayment r) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final due = r.nextDue(ref.read(clockProvider)());
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.event_repeat_rounded),
        title: Text(l10n.insightAddBillTitle(r.name)),
        content: Text(
          l10n.insightAddBillBody(Money.format(r.amountSen), DateFormat.yMMMd(locale).format(due)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmInsightBill'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.insightAddAsBill),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(insightActionsProvider).addAsBill(r);
      messenger.showMessage(l10n.insightBillAdded(r.name));
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _setBudget(BuildContext context, WidgetRef ref, BudgetSuggestion b, String name) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.pie_chart_outline_rounded),
        title: Text(l10n.insightBudgetConfirmTitle(name)),
        content: Text(l10n.insightBudgetConfirmBody(Money.format(b.suggestedSen))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmInsightBudget'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.insightSetBudget),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(insightActionsProvider).setBudget(b);
      messenger.showMessage(l10n.insightBudgetAdded);
    } on BudgetExistsException {
      messenger.showMessage(l10n.insightBudgetAdded);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }
}
