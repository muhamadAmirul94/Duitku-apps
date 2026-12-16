import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/month_switcher.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/transfer.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../../wallets/presentation/widgets/transfer_tile.dart';
import '../domain/money_transaction.dart';
import 'widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  MonthKey _month = AppDates.currentMonth();

  /// Null shows every wallet.
  int? _walletId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = (month: _month, walletId: _walletId);
    final ledger = ref.watch(monthLedgerProvider(query));
    final wallets = ref.watch(walletBalancesProvider).value ?? const <WalletBalance>[];
    final isCurrentMonth = _month == AppDates.currentMonth();
    // Active wallets, plus the filtered one if it has been archived.
    final filterWallets = [
      for (final b in wallets)
        if (!b.wallet.isArchived || b.wallet.id == _walletId) b.wallet,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navTransactions),
        actions: [
          IconButton(
            key: const Key('searchButton'),
            tooltip: l10n.searchTitle,
            onPressed: () => context.push(Routes.search),
            icon: const Icon(Icons.search_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          MonthSwitcher(
            month: _month,
            canGoNext: !isCurrentMonth,
            onChanged: (m) => setState(() => _month = m),
          ),
          if (filterWallets.length > 1)
            _WalletFilter(
              wallets: filterWallets,
              selectedId: _walletId,
              onChanged: (id) => setState(() => _walletId = id),
            ),
          Expanded(
            child: ledger.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(monthLedgerProvider(query))),
              data: (data) => data.isEmpty
                  ? Center(
                      child: EmptyState(
                        icon: Icons.event_note_rounded,
                        title: l10n.noTransactionsInMonth,
                        message: isCurrentMonth ? l10n.noTransactionsBody : null,
                      ),
                    )
                  : _LedgerList(ledger: data, walletId: _walletId, showWallet: filterWallets.length > 1),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletFilter extends StatelessWidget {
  const _WalletFilter({required this.wallets, required this.selectedId, required this.onChanged});

  final List<Wallet> wallets;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(l10n.allWallets),
              showCheckmark: false,
              selected: selectedId == null,
              onSelected: (_) => onChanged(null),
            ),
          ),
          for (final w in wallets)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(w.icon, size: 16, color: w.color),
                label: Text(w.label(l10n)),
                showCheckmark: false,
                selected: selectedId == w.id,
                onSelected: (_) => onChanged(selectedId == w.id ? null : w.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// One row of the list: a transaction or a transfer.
sealed class _Entry {
  const _Entry();

  DateTime get occurredAt;

  /// Effect on the day's net for the current filter.
  int netFor(int? walletId);
}

class _TxEntry extends _Entry {
  const _TxEntry(this.transaction);

  final MoneyTransaction transaction;

  @override
  DateTime get occurredAt => transaction.occurredAt;

  @override
  int netFor(int? walletId) => transaction.signedSen;
}

class _TransferEntry extends _Entry {
  const _TransferEntry(this.transfer);

  final Transfer transfer;

  @override
  DateTime get occurredAt => transfer.occurredAt;

  // Across all wallets a transfer changes nothing.
  @override
  int netFor(int? walletId) => walletId == null ? 0 : transfer.signedFor(walletId);
}

class _LedgerList extends StatelessWidget {
  const _LedgerList({required this.ledger, required this.walletId, required this.showWallet});

  final MonthLedger ledger;
  final int? walletId;
  final bool showWallet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = ledger.transactions;
    // Transfers are not income or expenses, so the totals use transactions only.
    final income = items.where((t) => t.signedSen > 0).fold<int>(0, (s, t) => s + t.amountSen);
    final expense = items.where((t) => t.signedSen < 0).fold<int>(0, (s, t) => s + t.amountSen);

    final entries = <_Entry>[
      for (final t in ledger.transactions) _TxEntry(t),
      for (final t in ledger.transfers) _TransferEntry(t),
    ]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    // Group by calendar day, newest first.
    final groups = <DateTime, List<_Entry>>{};
    for (final e in entries) {
      groups.putIfAbsent(AppDates.startOfDay(e.occurredAt), () => []).add(e);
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
          _DayHeader(day: entry.key, net: entry.value.fold<int>(0, (s, e) => s + e.netFor(walletId))),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final e in entry.value)
                    switch (e) {
                      _TxEntry(:final transaction) => TransactionTile(
                        transaction: transaction,
                        showDate: false,
                        showWallet: showWallet && walletId == null,
                        onTap: () => context.push(Routes.editTransaction(transaction.id)),
                      ),
                      _TransferEntry(:final transfer) => TransferTile(
                        transfer: transfer,
                        walletId: walletId,
                        showDate: false,
                        onTap: () => context.push(Routes.editTransfer(transfer.id)),
                      ),
                    },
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
  const _DayHeader({required this.day, required this.net});

  final DateTime day;
  final int net;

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
