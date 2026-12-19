import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../ads/presentation/ad_banner.dart';
import '../../bills/presentation/widgets/upcoming_bills_card.dart';
import '../../budgets/presentation/widgets/budget_summary_card.dart';
import '../../debts/presentation/widgets/debt_summary_card.dart';
import '../../forecast/presentation/outlook_card.dart';
import '../../insights/presentation/insights_card.dart';
import '../../networth/presentation/net_worth_card.dart';
import '../../profile/application/profile_controller.dart';
import '../../profile/presentation/profile_avatar.dart';
import '../../savings/presentation/widgets/savings_summary_card.dart';
import '../../settings/application/settings_controller.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../../wallets/presentation/widgets/wallets_strip.dart';
import '../../zakat/presentation/zakat_card.dart';
import '../application/dashboard_providers.dart';
import 'widgets/balance_card.dart';
import 'widgets/category_breakdown_card.dart';
import 'widgets/weekly_spending_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: dashboard.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => ErrorState(onRetry: () => ref.invalidate(dashboardProvider)),
          data: (data) => _DashboardBody(data: data),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
      children: [
        const _Greeting(),
        const SizedBox(height: 20),
        _Entrance(
          index: 0,
          child: BalanceCard(
            balanceSen: data.balanceSen,
            monthTotals: data.monthTotals,
            hidden: ref.watch(hideBalancesProvider),
            onToggleHidden: () => ref
                .read(settingsControllerProvider.notifier)
                .setHideBalances(!ref.read(hideBalancesProvider)),
          ),
        ),
        const SizedBox(height: 16),
        _Entrance(
          index: 1,
          // Equal-height cards even when one label wraps to two lines.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.south_west_rounded,
                    label: l10n.addIncome,
                    color: Theme.of(context).colorScheme.primary,
                    onTap: () =>
                        context.push('${Routes.newTransaction}?type=${TransactionType.income.dbValue}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.north_east_rounded,
                    label: l10n.addExpense,
                    color: Theme.of(context).colorScheme.error,
                    onTap: () =>
                        context.push('${Routes.newTransaction}?type=${TransactionType.expense.dbValue}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.swap_horiz_rounded,
                    label: l10n.transfer,
                    color: Theme.of(context).colorScheme.secondary,
                    onTap: () => context.push(Routes.newTransfer),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const _Entrance(index: 2, child: WalletsStrip()),
        const SizedBox(height: 16),
        const _Entrance(index: 2, child: UpcomingBillsCard()),
        const SizedBox(height: 16),
        const _Entrance(index: 2, child: InsightsCard()),
        const _Entrance(index: 2, child: OutlookCard()),
        const _Entrance(index: 2, child: NetWorthCard()),
        const _Entrance(index: 2, child: ZakatCard()),
        // These add their own spacing below, and nothing when they have nothing to show.
        const _Entrance(index: 2, child: DebtSummaryCard()),
        const _Entrance(index: 2, child: SavingsSummaryCard()),
        const _Entrance(index: 2, child: BudgetSummaryCard()),
        const SizedBox(height: 24),
        if (data.isEmpty)
          _Entrance(
            index: 2,
            child: Card(
              child: EmptyState(
                icon: Icons.receipt_long_rounded,
                title: l10n.noTransactionsTitle,
                message: l10n.noTransactionsBody,
              ),
            ),
          )
        else ...[
          _Entrance(index: 2, child: WeeklySpendingCard(days: data.last7Days)),
          const SizedBox(height: 16),
          _Entrance(index: 3, child: CategoryBreakdownCard(totals: data.expenseByCategory)),
          const SizedBox(height: 24),
          _Entrance(
            index: 4,
            child: Column(
              children: [
                SectionHeader(
                  title: l10n.recentTransactions,
                  action: l10n.seeAll,
                  onAction: () => context.go(Routes.transactions),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Column(
                      children: [
                        for (final t in data.recent)
                          TransactionTile(
                            transaction: t,
                            onTap: () => context.push(Routes.editTransaction(t.id)),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const AdBanner(),
      ],
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final profile = ref.watch(profileControllerProvider).value;
    final now = ref.watch(clockProvider)();
    final greeting = switch (now.hour) {
      < 12 => l10n.greetingMorning,
      < 15 => l10n.greetingAfternoon,
      < 19 => l10n.greetingEvening,
      _ => l10n.greetingNight,
    };
    final date = DateFormat.yMMMMEEEEd(Localizations.localeOf(context).toString()).format(now);

    return Row(
      children: [
        if (profile != null)
          GestureDetector(
            onTap: () => context.push(Routes.profileEdit),
            child: ProfileAvatar(profile: profile, size: 48),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile == null ? greeting : '$greeting, ${profile.firstName}',
                style: theme.textTheme.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                date,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 10),
              Text(label, style: theme.textTheme.labelLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

/// Staggered fade-and-rise entrance for dashboard sections.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: context.motion(Duration(milliseconds: 380 + index * 90)),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: child),
      ),
      child: child,
    );
  }
}
