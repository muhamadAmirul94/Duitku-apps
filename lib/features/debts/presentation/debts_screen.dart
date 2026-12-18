import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../premium/application/premium_controller.dart';
import '../../premium/presentation/premium_sheets.dart';
import '../application/debt_providers.dart';
import '../domain/debt.dart';
import 'debt_visuals.dart';
import 'pay_debt_sheet.dart';
import 'widgets/debt_tile.dart';

/// Debts the user owes, money owed to them, and settled debts.
class DebtsScreen extends ConsumerWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(debtOverviewProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.debtsTitle),
        actions: [
          IconButton(
            key: const Key('debtRemindersButton'),
            tooltip: l10n.debtReminderSettings,
            onPressed: () => context.push(Routes.debtReminders),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: l10n.addDebt,
            onPressed: () => context.push(Routes.newDebt()),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: overview.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(debtOverviewProvider)),
        data: (data) => data.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  child: EmptyState(
                    icon: Icons.handshake_outlined,
                    title: l10n.noDebtsTitle,
                    message: l10n.noDebtsBody,
                    action: Column(
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                          onPressed: () => context.push(Routes.newDebt()),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(l10n.addDebt),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () =>
                              context.push(Routes.newDebt(direction: DebtDirection.lent.dbValue)),
                          child: Text(l10n.addMoneyLent),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : _DebtsList(data: data),
      ),
    );
  }
}

class _DebtsList extends StatelessWidget {
  const _DebtsList({required this.data});

  final DebtOverview data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        _SummaryCard(data: data),
        if (data.overdue.isNotEmpty)
          _DueSection(key: const Key('overdueSection'), title: l10n.debtsOverdue, items: data.overdue),
        if (data.upcoming.isNotEmpty)
          _DueSection(
            key: const Key('upcomingSection'),
            title: l10n.debtsUpcoming(DebtOverview.upcomingDays),
            items: data.upcoming,
          ),
        if (data.owing.isNotEmpty) _Section(title: l10n.debtsYouOwe, items: data.owing),
        if (data.owedToMe.isNotEmpty) _Section(title: l10n.debtsOwedToYou, items: data.owedToMe),
        if (data.settled.isNotEmpty) _Section(title: l10n.debtsSettled, items: data.settled),
        if (data.archived.isNotEmpty) _ArchivedSection(items: data.archived),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: () => context.push(Routes.newDebt(direction: DebtDirection.lent.dbValue)),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addMoneyLent),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.data});

  final DebtOverview data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = data.plan;

    Widget stat(String label, int sen, Color color, Key key) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Money.format(sen),
              key: key,
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                stat(
                  l10n.debtsYouOwe,
                  data.totalOwedSen,
                  theme.colorScheme.onSurface,
                  const Key('totalOwed'),
                ),
                const SizedBox(width: 16),
                stat(
                  l10n.debtsOwedToYou,
                  data.totalOwedToMeSen,
                  context.finance.income,
                  const Key('totalOwedToMe'),
                ),
              ],
            ),
            if (data.totalOriginalSen > 0 && data.totalOwedSen > 0) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  key: const Key('debtProgressBar'),
                  value: data.progressPercent / 100,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.debtProgressLine(
                  data.progressPercent,
                  Money.format(data.totalRepaidSen),
                  Money.format(data.totalOriginalSen),
                ),
                key: const Key('debtProgressText'),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
            if (data.monthlyPaymentsSen > 0 && plan == null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.monthlyPaymentsTotal(Money.format(data.monthlyPaymentsSen)),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
            if (plan != null) ...[
              const Divider(height: 28),
              Row(
                children: [
                  Icon(
                    plan.finished ? Icons.flag_rounded : Icons.warning_amber_rounded,
                    size: 20,
                    color: plan.finished ? context.finance.income : context.finance.warning,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      plan.finished
                          ? l10n.debtFreeByEstimate(monthLabel(context, data.monthAt(plan.months - 1)))
                          : l10n.planNotFinished,
                      key: const Key('debtFreeBy'),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 30),
                child: Text(
                  l10n.monthlyPaymentsTotal(Money.format(data.monthlyPaymentsSen)),
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
              ),
            ],
            if (data.owing.any((s) => s.outstandingSen > 0)) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.push(Routes.payoffPlanner),
                  icon: const Icon(Icons.insights_rounded),
                  label: ref.watch(isPremiumProvider)
                      ? Text(l10n.debtFreedomPlanner)
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(child: Text(l10n.debtFreedomPlanner, textAlign: TextAlign.center)),
                            const SizedBox(width: 8),
                            const PremiumBadge(),
                          ],
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items});

  final String title;
  final List<DebtStatus> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 20, 6, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(color: context.finance.subtleText),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (final s in items) DebtTile(status: s, onTap: () => context.push(Routes.debt(s.debt.id))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Overdue or upcoming payments, each with a button to record it.
class _DueSection extends StatelessWidget {
  const _DueSection({super.key, required this.title, required this.items});

  final String title;
  final List<DebtStatus> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 20, 6, 8),
          child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: context.finance.subtleText)),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (final s in items)
                  _DueRow(status: s, key: Key('dueRow_${s.debt.id}'), payLabel: l10n.recordDebtPaymentShort),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DueRow extends StatelessWidget {
  const _DueRow({super.key, required this.status, required this.payLabel});

  final DebtStatus status;
  final String payLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final due = status.due!;
    final overdue = due.isOverdue;
    final amount = overdue ? due.overdueSen : due.nextAmountSen;
    final when = overdue
        ? l10n.debtOverdueSince(shortDate(context, due.overdueSince!))
        : dueWhenLabel(context, due);
    return InkWell(
      onTap: () => context.push(Routes.debt(status.debt.id)),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            DebtAvatar(kind: status.debt.kind, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.debt.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [when, if (amount != null && amount > 0) Money.format(amount)].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: overdue ? context.finance.expense : context.finance.subtleText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              key: Key('duePay_${status.debt.id}'),
              onPressed: () => showPayDebtSheet(
                context,
                status,
                amountSen: amount != null && amount > 0 && amount <= status.outstandingSen ? amount : null,
              ),
              child: Text(payLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Archived debts, folded away.
class _ArchivedSection extends StatelessWidget {
  const _ArchivedSection({required this.items});

  final List<DebtStatus> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: const Key('archivedDebts'),
          shape: const Border(),
          leading: const Icon(Icons.archive_outlined),
          title: Text(l10n.debtsArchived(items.length), style: theme.textTheme.titleSmall),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          children: [
            for (final s in items) DebtTile(status: s, onTap: () => context.push(Routes.debt(s.debt.id))),
          ],
        ),
      ),
    );
  }
}
