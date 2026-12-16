import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/bill_providers.dart';
import '../domain/bill.dart';
import 'pay_bill_sheet.dart';
import 'widgets/bill_tile.dart';

/// Bills, subscriptions and recurring income, grouped by when they are due.
class BillsScreen extends ConsumerWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(billOverviewProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.billsTitle),
        actions: [
          IconButton(
            tooltip: l10n.addBill,
            onPressed: () => context.push(Routes.newBill()),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: overview.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(billOverviewProvider)),
        data: (data) => data.isEmpty
            ? Center(
                child: EmptyState(
                  icon: Icons.event_repeat_rounded,
                  title: l10n.noBillsTitle,
                  message: l10n.noBillsBody,
                  action: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed: () => context.push(Routes.newBill()),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addBill),
                  ),
                ),
              )
            : _BillsList(data: data),
      ),
    );
  }
}

class _BillsList extends StatelessWidget {
  const _BillsList({required this.data});

  final BillOverview data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final attention = data.attention;
    final later = data.later;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.event_note_rounded, color: theme.colorScheme.onPrimaryContainer),
                ),
                const SizedBox(width: 14),
                Expanded(child: Text(l10n.dueThisMonth, style: theme.textTheme.titleSmall)),
                const SizedBox(width: 12),
                Text(
                  Money.format(data.dueThisMonthSen),
                  key: const Key('dueThisMonth'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (attention.isNotEmpty)
          _Section(title: l10n.billsAttention, bills: attention, today: data.today, pay: true),
        if (later.isNotEmpty) _Section(title: l10n.billsLater, bills: later, today: data.today, pay: false),
        if (data.paused.isNotEmpty)
          _Section(title: l10n.billsPaused, bills: data.paused, today: data.today, pay: false),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.bills, required this.today, required this.pay});

  final String title;
  final List<Bill> bills;
  final DateTime today;
  final bool pay;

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
                for (final b in bills)
                  BillTile(
                    bill: b,
                    today: today,
                    onTap: () => context.push(Routes.editBill(b.id)),
                    onPay: pay ? () => showPayBillSheet(context, b) : null,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
