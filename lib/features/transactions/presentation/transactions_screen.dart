import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/transaction_providers.dart';
import '../domain/money_transaction.dart';
import 'widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  MonthKey _month = AppDates.currentMonth();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final transactions = ref.watch(monthTransactionsProvider(_month));
    final isCurrentMonth = _month == AppDates.currentMonth();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navTransactions)),
      body: Column(
        children: [
          _MonthSwitcher(
            month: _month,
            canGoNext: !isCurrentMonth,
            onChanged: (m) => setState(() => _month = m),
          ),
          Expanded(
            child: transactions.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(monthTransactionsProvider(_month))),
              data: (items) => items.isEmpty
                  ? Center(
                      child: EmptyState(
                        icon: Icons.event_note_rounded,
                        title: l10n.noTransactionsInMonth,
                        message: isCurrentMonth ? l10n.noTransactionsBody : null,
                      ),
                    )
                  : _TransactionList(items: items),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({required this.month, required this.canGoNext, required this.onChanged});

  final MonthKey month;
  final bool canGoNext;
  final ValueChanged<MonthKey> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.previousMonth,
            onPressed: () => onChanged(AppDates.addMonths(month, -1)),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                DateFormat.yMMMM(locale).format(AppDates.startOfMonth(month)),
                key: ValueKey(month),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.nextMonth,
            onPressed: canGoNext ? () => onChanged(AppDates.addMonths(month, 1)) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _TransactionList extends StatelessWidget {
  const _TransactionList({required this.items});

  final List<MoneyTransaction> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final income = items.where((t) => t.signedSen > 0).fold<int>(0, (s, t) => s + t.amountSen);
    final expense = items.where((t) => t.signedSen < 0).fold<int>(0, (s, t) => s + t.amountSen);

    // Group by calendar day (items are already newest first).
    final groups = <DateTime, List<MoneyTransaction>>{};
    for (final t in items) {
      groups.putIfAbsent(AppDates.startOfDay(t.occurredAt), () => []).add(t);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Row(
              children: [
                _Stat(label: l10n.income, sen: income, color: context.finance.income),
                _Stat(label: l10n.expense, sen: expense, color: context.finance.expense),
                _Stat(label: l10n.net, sen: income - expense, color: Theme.of(context).colorScheme.onSurface),
              ],
            ),
          ),
        ),
        for (final entry in groups.entries) ...[
          _DayHeader(day: entry.key, items: entry.value),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final t in entry.value)
                    TransactionTile(
                      transaction: t,
                      showDate: false,
                      onTap: () => context.push(Routes.editTransaction(t.id)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.sen, required this.color});

  final String label;
  final int sen;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              Money.format(sen),
              style: theme.textTheme.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.items});

  final DateTime day;
  final List<MoneyTransaction> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final label = AppDates.isSameDay(day, now)
        ? l10n.today
        : AppDates.isSameDay(day, now.subtract(const Duration(days: 1)))
        ? l10n.yesterday
        : DateFormat.MMMEd(locale).format(day);
    final net = items.fold<int>(0, (s, t) => s + t.signedSen);

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 20, 6, 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
          Text(
            Money.format(net, showPlusSign: true),
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.finance.subtleText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
