import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/region/country.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/savings_providers.dart';
import '../domain/savings_account.dart';
import 'savings_visuals.dart';
import 'widgets/goal_card.dart';

/// Savings goals and manually tracked long-term savings.
class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(savingsOverviewProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.savingsTitle),
        actions: [
          IconButton(
            tooltip: l10n.addGoal,
            onPressed: () => context.push(Routes.newGoal),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: overview.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(savingsOverviewProvider)),
        data: (data) => data.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  child: EmptyState(
                    icon: Icons.savings_outlined,
                    title: l10n.noSavingsTitle,
                    message: Region.hariRaya ? l10n.noSavingsBody : l10n.noSavingsBodyUniversal,
                    action: Column(
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                          onPressed: () => context.push(Routes.newGoal),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(l10n.addGoal),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => context.push(Routes.newSavingsAccount),
                          child: Text(
                            Region.isMalaysia
                                ? l10n.trackLongTermSavings
                                : l10n.trackLongTermSavingsUniversal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : _SavingsList(data: data),
      ),
    );
  }
}

class _SavingsList extends StatelessWidget {
  const _SavingsList({required this.data});

  final SavingsOverview data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        _SummaryCard(data: data),
        const SizedBox(height: 24),
        SectionHeader(
          title: l10n.goalsSection,
          action: data.active.isEmpty ? null : l10n.addGoal,
          onAction: () => context.push(Routes.newGoal),
        ),
        if (data.active.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.noActiveGoals, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(Routes.newGoal),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addGoal),
                  ),
                ],
              ),
            ),
          )
        else
          for (final g in data.active)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GoalCard(status: g, onTap: () => context.push(Routes.goal(g.goal.id))),
            ),
        const SizedBox(height: 12),
        SectionHeader(
          title: l10n.longTermSavings,
          action: l10n.addSavingsAccount,
          onAction: () => context.push(Routes.newSavingsAccount),
        ),
        if (data.accounts.isEmpty)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.account_balance_rounded),
              title: Text(Region.isMalaysia ? l10n.trackLongTermSavings : l10n.trackLongTermSavingsUniversal),
              subtitle: Text(l10n.longTermSavingsNote),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.newSavingsAccount),
            ),
          )
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [for (final a in data.accounts) _AccountTile(status: a)]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              l10n.longTermSavingsNote,
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
          ),
        ],
        if (data.completed.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(title: l10n.completedGoals),
          for (final g in data.completed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GoalCard(status: g, onTap: () => context.push(Routes.goal(g.goal.id))),
            ),
        ],
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final SavingsOverview data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    Widget stat(String label, int sen, String? caption, Key key) => Expanded(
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
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(caption, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
          ],
        ],
      ),
    );

    final hasGoals = data.active.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stat(
                  l10n.savedForGoals,
                  data.activeSavedSen,
                  hasGoals ? l10n.goalTargetOf(Money.format(data.activeTargetSen)) : null,
                  const Key('savedForGoals'),
                ),
                if (data.accounts.isNotEmpty) ...[
                  const SizedBox(width: 16),
                  stat(l10n.longTermSavings, data.accountsTotalSen, null, const Key('longTermTotal')),
                ],
              ],
            ),
            if (hasGoals) ...[
              const SizedBox(height: 14),
              GoalProgressBar(
                fraction: data.activeTargetSen == 0 ? 0 : data.activeSavedSen / data.activeTargetSen,
                color: theme.colorScheme.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.status});

  final SavingsAccountStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final account = status.account;
    final latest = status.latest;
    final subtitle = account.subtitle(l10n);

    return ListTile(
      onTap: () => context.push(Routes.savingsAccount(account.id)),
      leading: SavingsAvatar(icon: account.kind.icon, color: account.kind.color, size: 40),
      title: Text(account.title(l10n), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            Money.format(status.balanceSen),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (latest != null)
            Text(
              dayLabel(context, latest.recordedOn),
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
        ],
      ),
    );
  }
}
