import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../ads/presentation/ad_banner.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../transactions/domain/finance_summary.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../application/report_providers.dart';
import '../domain/report.dart';
import 'report_labels.dart';
import 'widgets/export_sheet.dart';
import 'widgets/report_charts.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  TransactionType _categoryType = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selection = ref.watch(reportSelectionProvider);
    final report = ref.watch(reportProvider);
    final wallets =
        ref.watch(walletBalancesProvider).value?.map((b) => b.wallet).toList() ?? const <Wallet>[];
    final selectedWallet = wallets.where((w) => w.id == selection.filter.walletId).firstOrNull;
    final loaded = report.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navReports),
        actions: [
          IconButton(
            tooltip: l10n.searchTitle,
            onPressed: () => context.push(Routes.search),
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            key: const Key('exportButton'),
            tooltip: l10n.exportTitle,
            onPressed: loaded == null || loaded.isEmpty
                ? null
                : () =>
                      showExportSheet(context, ref, report: loaded, walletName: selectedWallet?.label(l10n)),
            icon: const Icon(Icons.file_download_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _PeriodBar(selection: selection),
          _FilterBar(selection: selection, wallets: wallets, selectedWallet: selectedWallet),
          Expanded(
            child: report.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(reportProvider)),
              data: (r) => r.isEmpty
                  ? Center(
                      child: EmptyState(
                        icon: Icons.insights_rounded,
                        title: l10n.reportEmptyTitle,
                        message: l10n.reportEmptyBody,
                      ),
                    )
                  : ListView(
                      key: const Key('reportList'),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      children: [
                        _SummaryCard(report: r),
                        const SizedBox(height: 16),
                        _ChartCard(
                          title: r.filterType == null
                              ? l10n.reportIncomeVsExpense
                              : r.filterType == TransactionType.income
                              ? l10n.income
                              : l10n.expense,
                          legend: r.filterType == null,
                          child: IncomeExpenseChart(
                            report: r,
                            showIncome: r.filterType != TransactionType.expense,
                            showExpense: r.filterType != TransactionType.income,
                          ),
                        ),
                        if (r.filterType == null) ...[
                          const SizedBox(height: 16),
                          _ChartCard(
                            title: l10n.reportCashFlow,
                            subtitle: l10n.reportCashFlowHint,
                            child: CashFlowChart(report: r),
                          ),
                        ],
                        const SizedBox(height: 16),
                        _CategoryCard(
                          report: r,
                          type: r.filterType ?? _categoryType,
                          onTypeChanged: r.filterType == null
                              ? (t) => setState(() => _categoryType = t)
                              : null,
                        ),
                        const AdBanner(),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodBar extends ConsumerWidget {
  const _PeriodBar({required this.selection});

  final ReportSelection selection;

  Future<void> _pickCustom(BuildContext context, WidgetRef ref) async {
    final now = ref.read(clockProvider)();
    final current = selection.rangeAt(now);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(start: current.start, end: current.lastDay),
    );
    if (picked != null) {
      ref.read(reportSelectionProvider.notifier).setCustom(DateRange.days(picked.start, picked.end));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final controller = ref.read(reportSelectionProvider.notifier);
    return SizedBox(
      height: 48,
      child: ListView(
        key: const Key('periodBar'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final p in ReportPreset.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: Key('preset_${p.name}'),
                avatar: p == ReportPreset.custom ? const Icon(Icons.date_range_rounded, size: 16) : null,
                label: Text(
                  p == ReportPreset.custom &&
                          selection.preset == ReportPreset.custom &&
                          selection.custom != null
                      ? selection.custom!.label(locale)
                      : p.label(l10n),
                ),
                showCheckmark: false,
                selected: selection.preset == p,
                onSelected: (_) =>
                    p == ReportPreset.custom ? _pickCustom(context, ref) : controller.setPreset(p),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.selection, required this.wallets, required this.selectedWallet});

  final ReportSelection selection;
  final List<Wallet> wallets;
  final Wallet? selectedWallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(reportSelectionProvider.notifier);
    final type = selection.filter.type;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final (value, label) in [
            (null, l10n.reportAllTypes),
            (TransactionType.income, l10n.income),
            (TransactionType.expense, l10n.expense),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: Key('type_${value?.name ?? 'all'}'),
                label: Text(label),
                showCheckmark: false,
                selected: type == value,
                onSelected: (_) => controller.setType(value),
              ),
            ),
          if (wallets.length > 1) ...[
            WalletFilterChip(wallets: wallets, selected: selectedWallet, onChanged: controller.setWallet),
          ],
        ],
      ),
    );
  }
}

/// A chip that shows the chosen wallet and opens a list of all wallets.
class WalletFilterChip extends StatelessWidget {
  const WalletFilterChip({super.key, required this.wallets, required this.selected, required this.onChanged});

  final List<Wallet> wallets;
  final Wallet? selected;
  final ValueChanged<int?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<(int?,)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(l10n.allWallets),
                trailing: selected == null ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, (null,)),
              ),
              for (final w in wallets)
                ListTile(
                  key: Key('walletOption_${w.id}'),
                  leading: Icon(w.icon, color: w.color),
                  title: Text(w.label(l10n)),
                  subtitle: w.isArchived ? Text(l10n.archivedLabel) : null,
                  trailing: selected?.id == w.id ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.pop(context, (w.id,)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onChanged(picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InputChip(
      key: const Key('walletFilterChip'),
      avatar: Icon(selected?.icon ?? Icons.account_balance_wallet_outlined, size: 16, color: selected?.color),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(selected?.label(l10n) ?? l10n.allWallets, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 2),
          const Icon(Icons.arrow_drop_down_rounded, size: 20),
        ],
      ),
      selected: selected != null,
      showCheckmark: false,
      onPressed: () => _pick(context),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final type = report.filterType;
    final net = report.netSen;
    final change = report.expenseChangePercent;
    final largest = report.largestExpense;
    final rate = report.savingsRatePercent;

    final insights = <(IconData, String)>[
      if (type == null && rate != null)
        (
          Icons.savings_outlined,
          rate >= 0 ? l10n.reportKeptPercent(rate) : l10n.reportOverspentPercent(-rate),
        ),
      if (type != TransactionType.income && report.expenseSen > 0)
        (Icons.today_outlined, l10n.reportDailyAverageValue(Money.format(report.averageDailyExpenseSen))),
      if (type != TransactionType.income && change != null)
        (
          change > 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          change > 0
              ? l10n.reportSpendingUp(change)
              : change < 0
              ? l10n.reportSpendingDown(-change)
              : l10n.reportSpendingSame,
        ),
      if (type != TransactionType.income && largest != null)
        (
          Icons.local_fire_department_outlined,
          l10n.reportLargestExpense(Money.format(largest.amountSen), largest.category.label(l10n)),
        ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              report.range.label(locale),
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
            const SizedBox(height: 4),
            Text(
              type == TransactionType.income
                  ? l10n.income
                  : type == TransactionType.expense
                  ? l10n.reportTotalSpent
                  : l10n.reportNetLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                key: const Key('reportHeadline'),
                type == TransactionType.income
                    ? Money.format(report.incomeSen)
                    : type == TransactionType.expense
                    ? Money.format(report.expenseSen)
                    : Money.format(net, showPlusSign: true),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: type == TransactionType.income || (type == null && net > 0)
                      ? context.finance.income
                      : type == TransactionType.expense || net < 0
                      ? context.finance.expense
                      : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (type == null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  _MiniStat(label: l10n.income, sen: report.incomeSen, color: context.finance.income),
                  _MiniStat(label: l10n.expense, sen: report.expenseSen, color: context.finance.expense),
                ],
              ),
            ],
            if (insights.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              for (final (icon, text) in insights)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.sen, required this.color});

  final String label;
  final int sen;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Money.format(sen),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child, this.subtitle, this.legend = false});

  final String title;
  final String? subtitle;
  final bool legend;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 18, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                    ),
                  if (legend)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 14,
                        children: [
                          _Legend(color: context.finance.income, label: l10n.income),
                          _Legend(color: context.finance.expense, label: l10n.expense),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.report, required this.type, required this.onTypeChanged});

  final Report report;
  final TransactionType type;
  final ValueChanged<TransactionType>? onTypeChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final totals = report.categoryTotals(type);
    final sum = totals.fold<int>(0, (s, c) => s + c.totalSen);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: l10n.reportByCategory),
            if (onTypeChanged != null) ...[
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<TransactionType>(
                  key: const Key('categoryTypeToggle'),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: TransactionType.expense, label: Text(l10n.expense)),
                    ButtonSegment(value: TransactionType.income, label: Text(l10n.income)),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) => onTypeChanged!(s.first),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (totals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    type == TransactionType.expense ? l10n.reportNoSpending : l10n.reportNoIncome,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            else
              for (final c in totals) _CategoryRow(total: c, sum: sum),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.total, required this.sum});

  final CategoryTotal total;
  final int sum;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final percent = sum == 0 ? 0 : total.totalSen * 100 ~/ sum;
    final category = total.category;
    return InkWell(
      key: Key('categoryRow_${category.id}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(Routes.categoryReport(category.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            CategoryAvatar(category: category, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          category.label(l10n),
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Money.format(total.totalSen),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: sum == 0 ? 0 : total.totalSen / sum,
                            minHeight: 6,
                            color: category.color,
                            backgroundColor: category.color.withValues(alpha: 0.12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '$percent%',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: context.finance.subtleText),
          ],
        ),
      ),
    );
  }
}
