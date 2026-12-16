import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../premium/application/premium_controller.dart';
import '../../premium/presentation/premium_sheets.dart';
import '../application/debt_providers.dart';
import '../domain/debt.dart';
import '../domain/payoff.dart';
import 'debt_visuals.dart';

/// Snowball or avalanche plan for the debts the user owes, with an optional
/// extra monthly amount.
class PayoffPlannerScreen extends ConsumerWidget {
  const PayoffPlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(debtOverviewProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.payoffPlanner)),
      body: !ref.watch(isPremiumProvider)
          ? const _PlannerLocked()
          : overview.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(debtOverviewProvider)),
              data: (data) => _Planner(data: data),
            ),
    );
  }
}

/// What the planner does, for free users, with the way to Premium.
class _PlannerLocked extends StatelessWidget {
  const _PlannerLocked();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        key: const Key('plannerLocked'),
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(Icons.insights_rounded, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            const PremiumBadge(),
            const SizedBox(height: 12),
            Text(l10n.plannerLockedTitle, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              l10n.plannerLockedBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('plannerGetPremium'),
              onPressed: () => context.push(Routes.premium),
              icon: const Icon(Icons.workspace_premium_rounded),
              label: Text(l10n.getPremium),
            ),
          ],
        ),
      ),
    );
  }
}

class _Planner extends ConsumerStatefulWidget {
  const _Planner({required this.data});

  final DebtOverview data;

  @override
  ConsumerState<_Planner> createState() => _PlannerState();
}

class _PlannerState extends ConsumerState<_Planner> {
  late PayoffStrategy _strategy = widget.data.strategy;
  late final TextEditingController _extra = TextEditingController(
    text: widget.data.extraSen == 0 ? '' : Money.toInputText(widget.data.extraSen),
  );
  bool _saving = false;

  int get _extraSen => Money.parseToSen(_extra.text) ?? 0;

  @override
  void initState() {
    super.initState();
    _extra.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(debtActionsProvider).savePlan(_strategy, _extraSen);
      messenger.showMessage(l10n.planSaved);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = widget.data;
    final debts = data.planDebts;
    final unplanned = data.unplanned;

    if (debts.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.insights_rounded,
            title: l10n.plannerEmptyTitle,
            message: unplanned.isEmpty ? l10n.plannerEmptyBody : l10n.plannerNeedsPayments,
          ),
        ),
      );
    }

    final plan = PayoffPlanner.simulate(debts, strategy: _strategy, extraSen: _extraSen);
    final baseline = PayoffPlanner.simulate(debts, rollover: false);
    final byId = {for (final s in data.owing) s.debt.id: s.debt};
    final order = [
      for (final d in PayoffPlanner.order(debts, _strategy))
        if (byId[d.id] case final debt?) (debt, plan.payoffIndex[d.id]),
    ]..sort((a, b) => (a.$2 ?? 1 << 30).compareTo(b.$2 ?? 1 << 30));
    final savedMonths = baseline.months - plan.months;
    final savedInterest = baseline.totalInterestSen - plan.totalInterestSen;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(l10n.plannerIntro, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<PayoffStrategy>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: PayoffStrategy.avalanche, label: Text(l10n.strategyAvalanche)),
                    ButtonSegment(value: PayoffStrategy.snowball, label: Text(l10n.strategySnowball)),
                  ],
                  selected: {_strategy},
                  onSelectionChanged: (s) => setState(() => _strategy = s.first),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _strategy == PayoffStrategy.avalanche
                    ? l10n.strategyAvalancheHelp
                    : l10n.strategySnowballHelp,
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
              const SizedBox(height: 20),
              TextFormField(
                key: const Key('plannerExtraField'),
                controller: _extra,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [AmountInputFormatter()],
                decoration: InputDecoration(
                  labelText: l10n.plannerExtraLabel,
                  helperText: l10n.plannerExtraHelp(Money.format(data.monthlyPaymentsSen)),
                  helperMaxLines: 2,
                  prefixText: '${Money.symbol} ',
                ),
              ),
              const SizedBox(height: 20),
              _ResultCard(
                plan: plan,
                monthLabelText: plan.finished ? monthLabel(context, data.monthAt(plan.months - 1)) : null,
              ),
              if (plan.finished && baseline.finished && (savedMonths > 0 || savedInterest > 0))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.trending_down_rounded, color: context.finance.income, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.plannerSavings(
                            durationLabel(l10n, savedMonths < 0 ? 0 : savedMonths),
                            Money.format(savedInterest < 0 ? 0 : savedInterest),
                          ),
                          key: const Key('plannerSavings'),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 24, 6, 8),
                child: Text(l10n.plannerOrder, style: theme.textTheme.titleSmall),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    children: [
                      for (var i = 0; i < order.length; i++)
                        _OrderRow(
                          position: i + 1,
                          debt: order[i].$1,
                          paidOff: order[i].$2 == null
                              ? null
                              : monthLabel(context, data.monthAt(order[i].$2!)),
                        ),
                    ],
                  ),
                ),
              ),
              if (unplanned.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    l10n.plannerNotIncluded(unplanned.map((s) => s.debt.name).join(', ')),
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.warning),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                l10n.plannerDisclaimer,
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.savePlan)),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.plan, required this.monthLabelText});

  final PayoffResult plan;
  final String? monthLabelText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    const onBrand = Colors.white;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(24)),
      child: plan.finished
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.debtFreeLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy200),
                ),
                const SizedBox(height: 4),
                Text(
                  monthLabelText!,
                  key: const Key('plannerDebtFree'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: onBrand,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  durationLabel(l10n, plan.months),
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy200),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.interestToPay,
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy200),
                      ),
                    ),
                    Text(
                      Money.format(plan.totalInterestSen),
                      key: const Key('plannerInterest'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: onBrand,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.planNotFinishedLong,
                    style: theme.textTheme.bodyMedium?.copyWith(color: onBrand),
                  ),
                ),
              ],
            ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.position, required this.debt, required this.paidOff});

  final int position;
  final Debt debt;
  final String? paidOff;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(
              '$position',
              style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(width: 12),
          DebtAvatar(kind: debt.kind, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              debt.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            paidOff == null ? l10n.notPaidOff : l10n.paidOffIn(paidOff!),
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
        ],
      ),
    );
  }
}
