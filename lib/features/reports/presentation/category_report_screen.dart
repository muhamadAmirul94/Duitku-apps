import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../application/report_providers.dart';
import '../domain/report.dart';
import 'report_labels.dart';
import 'widgets/report_charts.dart';

/// One category within the period and filters chosen on the Reports tab.
class CategoryReportScreen extends ConsumerWidget {
  const CategoryReportScreen({super.key, required this.categoryId});

  final int categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final report = ref.watch(categoryReportProvider(categoryId));
    final overall = ref.watch(reportProvider).value;
    final category = report.value?.transactions.firstOrNull?.category;

    return Scaffold(
      appBar: AppBar(title: Text(category?.label(l10n) ?? l10n.reportByCategory)),
      body: report.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(categoryReportProvider(categoryId))),
        data: (r) {
          if (r.isEmpty) {
            return Center(
              child: EmptyState(
                icon: Icons.insights_rounded,
                title: l10n.reportEmptyTitle,
                message: l10n.reportEmptyBody,
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _Header(report: r, overall: overall),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 18, 18, 12),
                  child: IncomeExpenseChart(
                    report: r,
                    showIncome: r.incomeSen > 0,
                    showExpense: r.incomeSen == 0 || r.expenseSen > 0,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 20, 6, 8),
                child: Text(l10n.reportTransactions, style: Theme.of(context).textTheme.titleSmall),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Column(
                    children: [
                      for (final t in r.transactions)
                        TransactionTile(
                          transaction: t,
                          showWallet: true,
                          onTap: () => context.push(Routes.editTransaction(t.id)),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.report, required this.overall});

  final Report report;
  final Report? overall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final category = report.transactions.first.category;
    final isIncome = category.type == TransactionType.income;
    final total = isIncome ? report.incomeSen : report.expenseSen;
    final typeTotal = overall == null ? 0 : (isIncome ? overall!.incomeSen : overall!.expenseSen);
    final share = typeTotal == 0 ? null : total * 100 ~/ typeTotal;
    final count = report.transactions.length;
    final previous = report.previous;
    final before = previous == null ? 0 : (isIncome ? previous.incomeSen : previous.expenseSen);
    final change = before == 0 ? null : (total - before) * 100 ~/ before;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryAvatar(category: category),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.range.label(locale),
                        style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          key: const Key('categoryTotal'),
                          Money.format(total),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: isIncome ? context.finance.income : context.finance.expense,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            if (share != null)
              _Line(
                icon: Icons.pie_chart_outline_rounded,
                text: isIncome ? l10n.reportShareOfIncome(share) : l10n.reportShareOfSpending(share),
              ),
            _Line(
              icon: Icons.receipt_long_outlined,
              text: l10n.reportCountAverage(count, Money.format(total ~/ count)),
            ),
            if (change != null)
              _Line(
                icon: change > 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                text: change > 0
                    ? l10n.reportChangeUp(change)
                    : change < 0
                    ? l10n.reportChangeDown(-change)
                    : l10n.reportChangeSame,
              ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
