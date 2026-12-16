import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../debts/presentation/debt_visuals.dart' show durationLabel;
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../application/savings_providers.dart';
import '../data/goal_repository.dart';
import '../domain/goal.dart';
import 'goal_money_sheet.dart';
import 'savings_visuals.dart';
import 'widgets/goal_card.dart';

/// One goal: progress, what to save each month, and its history.
class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});

  final int goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(goalStatusProvider(goalId));
    return status.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(goalStatusProvider(goalId))),
      ),
      // A deleted goal shows an empty page while the screen closes.
      data: (s) => s == null ? Scaffold(appBar: AppBar()) : _GoalDetail(status: s),
    );
  }
}

class _GoalDetail extends ConsumerWidget {
  const _GoalDetail({required this.status});

  final GoalStatus status;

  Goal get goal => status.goal;

  Future<void> _setArchived(BuildContext context, WidgetRef ref, bool archived) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(savingsActionsProvider).setGoalArchived(goal.id, archived: archived);
      messenger.showMessage(archived ? l10n.goalMarkedDone : l10n.goalReopened);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteGoalTitle),
        content: Text(l10n.deleteGoalBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmDeleteGoal'),
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      context.pop();
      await ref.read(savingsActionsProvider).deleteGoal(goal.id);
      messenger.showMessage(l10n.goalDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.name),
        actions: [
          IconButton(
            tooltip: l10n.editGoal,
            onPressed: () => context.push(Routes.editGoal(goal.id)),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            key: const Key('goalMenu'),
            onSelected: (v) => switch (v) {
              'done' => _setArchived(context, ref, true),
              'reopen' => _setArchived(context, ref, false),
              'delete' => _delete(context, ref),
              _ => null,
            },
            itemBuilder: (context) => [
              if (goal.isArchived)
                PopupMenuItem(value: 'reopen', child: Text(l10n.reopenGoal))
              else
                PopupMenuItem(value: 'done', child: Text(l10n.markGoalDone)),
              PopupMenuItem(
                value: 'delete',
                child: Text(l10n.delete, style: TextStyle(color: theme.colorScheme.error)),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          _HeroCard(status: status),
          if (status.isReached && !goal.isArchived) ...[
            const SizedBox(height: 16),
            Card(
              color: context.finance.income.withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.emoji_events_rounded, color: context.finance.income),
                        const SizedBox(width: 10),
                        Expanded(child: Text(l10n.goalReached, style: theme.textTheme.titleSmall)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(l10n.goalReachedBanner, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 10),
                    FilledButton.tonal(
                      key: const Key('markGoalDoneButton'),
                      onPressed: () => _setArchived(context, ref, true),
                      child: Text(l10n.markGoalDone),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (!goal.isArchived) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: const Key('addToGoalButton'),
                    onPressed: () => showGoalMoneySheet(context, status),
                    child: Text(l10n.addToGoal, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                if (status.savedSen > 0) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('withdrawFromGoalButton'),
                      onPressed: () => showGoalMoneySheet(context, status, withdraw: true),
                      child: Text(l10n.withdrawFromGoal, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 16),
          _Facts(status: status),
          _History(status: status),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.status});

  final GoalStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final goal = status.goal;
    final color = goal.kind.color;
    final (line, lineColor) = goalStatusLine(context, status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SavingsAvatar(icon: goal.kind.icon, color: color, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.goalSavedLabel,
                        style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Money.format(status.savedSen),
                          key: const Key('goalSaved'),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${status.percent}%',
                  style: theme.textTheme.titleLarge?.copyWith(color: color, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GoalProgressBar(fraction: status.fraction, color: color, height: 10),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.goalTargetOf(Money.format(status.targetSen)),
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                  ),
                ),
                if (!status.isReached)
                  Text(
                    l10n.goalRemaining(Money.format(status.remainingSen)),
                    key: const Key('goalRemaining'),
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
            const Divider(height: 24),
            Text(
              line,
              key: const Key('goalStatusLine'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: lineColor,
                fontWeight: lineColor == null ? null : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Facts extends ConsumerWidget {
  const _Facts({required this.status});

  final GoalStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final goal = status.goal;
    final date = goal.targetDate;
    final wallets = ref.watch(walletBalancesProvider).value ?? const <WalletBalance>[];
    final wallet = wallets.where((b) => b.wallet.id == goal.walletId).firstOrNull?.wallet;
    final need = status.monthlyNeedSen;
    final months = status.monthsLeft;

    final facts = <(String, String)>[
      (l10n.goalKindLabel, goal.kind.label(l10n)),
      if (date != null) (l10n.goalTargetDate, dayLabel(context, date)),
      if (months != null && !status.isReached) (l10n.timeLeft, durationLabel(l10n, months)),
      if (need != null) (l10n.goalMonthlyNeed, Money.format(need)),
      (l10n.goalThisMonth, Money.format(status.savedThisMonthSen, showPlusSign: true)),
      if (wallet != null) (l10n.goalKeptIn, wallet.label(l10n)),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
        child: Column(
          children: [
            for (final (label, value) in facts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        label,
                        style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.status});

  final GoalStatus status;

  Future<void> _deleteEntry(BuildContext context, WidgetRef ref, GoalEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteGoalEntryTitle),
        content: Text(entry.transferId == null ? l10n.deleteGoalEntryBody : l10n.deleteGoalEntryTransferBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmDeleteEntry'),
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(savingsActionsProvider).deleteEntry(entry.id);
      messenger.showMessage(l10n.goalEntryDeleted);
    } on GoalWithdrawalTooHighException {
      messenger.showMessage(l10n.goalEntryDeleteBelowZero);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final entries = ref.watch(goalEntriesProvider(status.goal.id)).value;
    if (entries == null) return const SizedBox.shrink();
    final wallets = <int, Wallet>{
      for (final b in ref.watch(walletBalancesProvider).value ?? const <WalletBalance>[])
        b.wallet.id: b.wallet,
    };
    final locale = Localizations.localeOf(context).toString();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: l10n.goalHistory),
          Card(
            child: entries.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      l10n.goalNoEntries,
                      style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        for (final e in entries)
                          ListTile(
                            key: Key('goalEntry_${e.id}'),
                            leading: Icon(
                              e.isDeposit ? Icons.south_west_rounded : Icons.north_east_rounded,
                              color: e.isDeposit ? context.finance.income : context.finance.expense,
                            ),
                            title: Text(
                              Money.format(e.amountSen, showPlusSign: true),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            subtitle: Text(
                              [
                                DateFormat.yMMMd(locale).format(e.occurredAt),
                                _movedLabel(l10n, e, wallets[e.otherWalletId]),
                              ].join(' · '),
                            ),
                            trailing: IconButton(
                              tooltip: l10n.delete,
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => _deleteEntry(context, ref, e),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  static String _movedLabel(AppLocalizations l10n, GoalEntry e, Wallet? other) {
    if (e.transferId == null || other == null) return l10n.goalEntryNotMoved;
    return e.isDeposit ? l10n.goalEntryFrom(other.label(l10n)) : l10n.goalEntryTo(other.label(l10n));
  }
}
