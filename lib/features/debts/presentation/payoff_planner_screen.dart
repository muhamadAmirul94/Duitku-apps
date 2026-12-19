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
import 'widgets/planner_sections.dart';

/// Snowball or avalanche plan for the debts the user owes, with an optional
/// extra monthly amount.
class PayoffPlannerScreen extends ConsumerWidget {
  const PayoffPlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(debtOverviewProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.debtFreedomPlanner)),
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

  bool get _changed => _strategy != widget.data.strategy || _extraSen != widget.data.extraSen;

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

  Future<void> _reorder(List<PlanDebt> ordered, int from, int to) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ids = [for (final d in ordered) d.id];
    final moved = ids.removeAt(from);
    ids.insert(to, moved);
    try {
      await ref.read(debtActionsProvider).setPriorities(ids);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _setExtraAllowed(int id, bool allowed) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(debtActionsProvider).setExtraAllowed(id, allowed);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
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

    final comparison = PlanComparison.of(debts, _extraSen);
    final plan = comparison.of(_strategy);
    final baseline = comparison.minimumOnly;
    final startSen = debts.fold(0, (sum, d) => sum + d.balanceSen);
    final byId = {for (final s in data.owing) s.debt.id: s};
    final ordered = PayoffPlanner.order(debts, _strategy);
    final savedMonths = baseline.months - plan.months;
    final savedInterest = comparison.interestSaved(_strategy);
    final strategyHelp = switch (_strategy) {
      PayoffStrategy.avalanche => l10n.strategyAvalancheHelp,
      PayoffStrategy.snowball => l10n.strategySnowballHelp,
      PayoffStrategy.manual => l10n.strategyManualHelp,
    };

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              _ProgressHeader(data: data),
              const RecommendationCard(),
              PlannerSection(
                title: l10n.plannerStrategyTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.plannerIntro, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<PayoffStrategy>(
                        key: const Key('strategySelector'),
                        showSelectedIcon: false,
                        segments: [
                          for (final st in PayoffStrategy.values)
                            ButtonSegment(value: st, label: Text(strategyLabel(l10n, st))),
                        ],
                        selected: {_strategy},
                        onSelectionChanged: (s) => setState(() => _strategy = s.first),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strategyHelp,
                      key: const Key('strategyHelp'),
                      style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                    ),
                    if (_strategy == PayoffStrategy.snowball) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.strategySnowballNote,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.finance.subtleText,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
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
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _ResultCard(
                plan: plan,
                anyIslamic: data.owing.any((s) => s.debt.isIslamic),
                monthLabelText: plan.finished ? monthLabel(context, data.monthAt(plan.months - 1)) : null,
              ),
              if (plan.finished && baseline.finished && (savedMonths > 0 || (savedInterest ?? 0) > 0))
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
                            Money.format(savedInterest ?? 0),
                          ),
                          key: const Key('plannerSavings'),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              PlannerSection(
                title: l10n.plannerOrder,
                subtitle: _strategy == PayoffStrategy.manual ? l10n.plannerOrderManualHelp : null,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: _strategy == PayoffStrategy.manual
                        ? ReorderableListView(
                            key: const Key('manualOrder'),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            onReorderItem: (from, to) => _reorder(ordered, from, to),
                            children: [
                              for (final (i, d) in ordered.indexed)
                                if (byId[d.id] case final s?)
                                  _OrderRow(
                                    key: ValueKey('order_${d.id}'),
                                    position: i + 1,
                                    status: s,
                                    paidOff: _paidOff(context, plan, d.id),
                                    dragIndex: i,
                                    onMove: (delta) => _reorder(ordered, i, i + delta),
                                    canMoveUp: i > 0,
                                    canMoveDown: i < ordered.length - 1,
                                  ),
                            ],
                          )
                        : Column(
                            children: [
                              for (final (i, d) in ordered.indexed)
                                if (byId[d.id] case final s?)
                                  _OrderRow(
                                    position: i + 1,
                                    status: s,
                                    paidOff: _paidOff(context, plan, d.id),
                                  ),
                            ],
                          ),
                  ),
                ),
              ),
              PlannerSection(
                title: l10n.plannerExtraAllowedTitle,
                subtitle: l10n.plannerExtraAllowedHelp,
                child: Card(
                  child: Column(
                    children: [
                      for (final d in debts)
                        if (byId[d.id] case final s?)
                          SwitchListTile(
                            key: Key('extraAllowed_${d.id}'),
                            value: s.debt.extraAllowed,
                            title: Text(s.debt.name),
                            subtitle: Text(
                              s.debt.extraAllowed ? l10n.extraAllowedOn : l10n.extraAllowedOff,
                              style: theme.textTheme.bodySmall,
                            ),
                            onChanged: (v) => _setExtraAllowed(d.id, v),
                          ),
                    ],
                  ),
                ),
              ),
              PlannerSection(
                title: l10n.comparisonTitle,
                subtitle: l10n.comparisonSubtitle(Money.format(_extraSen)),
                child: StrategyComparison(comparison: comparison, selected: _strategy, monthAt: data.monthAt),
              ),
              PlannerSection(
                title: l10n.timelineTitle,
                child: PayoffTimeline(
                  plan: plan,
                  minimumOnly: baseline,
                  startSen: startSen,
                  monthAt: data.monthAt,
                ),
              ),
              PlannerSection(
                title: l10n.milestonesTitle,
                child: Milestones(plan: plan, startSen: startSen, monthAt: data.monthAt),
              ),
              if (data.monthlyPaymentsSen > 0)
                PlannerSection(
                  title: l10n.whatIfTitle,
                  child: WhatIfCard(
                    debts: debts,
                    strategy: _strategy,
                    extraSen: _extraSen,
                    monthlySen: data.monthlyPaymentsSen,
                    monthAt: data.monthAt,
                  ),
                ),
              PlannerSection(title: l10n.repaidByMonthTitle, child: const RepaidByMonth()),
              PlannerSection(
                title: l10n.calendarTitle,
                child: RepaymentCalendar(entries: repaymentCalendar(data.owing, data.today)),
              ),
              if (unplanned.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    l10n.plannerNotIncluded(unplanned.map((s) => s.debt.name).join(', ')),
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.warning),
                  ),
                ),
              PlannerSection(
                title: l10n.assumptionsTitle,
                child: Text(
                  [
                    l10n.assumptionEstimates,
                    l10n.assumptionInterest,
                    l10n.assumptionPayments,
                    l10n.assumptionExcluded,
                    l10n.plannerDisclaimer,
                  ].map((t) => '• $t').join('\n'),
                  key: const Key('plannerAssumptions'),
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText, height: 1.5),
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('savePlanButton'),
                onPressed: _saving || !_changed ? null : _save,
                child: Text(l10n.savePlan),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String? _paidOff(BuildContext context, PayoffResult plan, int id) => switch (plan.payoffIndex[id]) {
    final i? => monthLabel(context, widget.data.monthAt(i)),
    null => null,
  };
}

/// Overall progress: repaid so far and what is still owed.
class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.data});

  final DebtOverview data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final percent = data.progressPercent;
    return Card(
      key: const Key('plannerProgress'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: percent / 100,
                      strokeWidth: 7,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      color: context.finance.income,
                    ),
                  ),
                  FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        '$percent%',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.leftToPay,
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Money.format(data.totalOwedSen),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.monthlyPaymentsTotal(Money.format(data.monthlyPaymentsSen)),
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                  ),
                  if (data.totalRepaidSen > 0)
                    Text(
                      l10n.debtRepaidSoFar(Money.format(data.totalRepaidSen)),
                      style: theme.textTheme.bodySmall?.copyWith(color: context.finance.income),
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

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.plan, required this.monthLabelText, this.anyIslamic = false});

  final PayoffResult plan;

  /// Some debts are Islamic financing: the total covers interest and profit.
  final bool anyIslamic;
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
                        anyIslamic ? l10n.interestOrProfitToPay : l10n.interestToPay,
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
  const _OrderRow({
    super.key,
    required this.position,
    required this.status,
    required this.paidOff,
    this.dragIndex,
    this.onMove,
    this.canMoveUp = false,
    this.canMoveDown = false,
  });

  final int position;
  final DebtStatus status;
  final String? paidOff;

  /// Set in manual order: the row can be dragged, or moved with the up and down buttons.
  final int? dragIndex;
  final ValueChanged<int>? onMove;
  final bool canMoveUp;
  final bool canMoveDown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final debt = status.debt;
    final details = [
      paidOff == null ? l10n.notPaidOff : l10n.paidOffIn(paidOff!),
      if (!debt.extraAllowed) l10n.extraAllowedOff,
    ].join(' · ');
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  debt.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(details, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
              ],
            ),
          ),
          if (onMove != null) ...[
            IconButton(
              key: Key('moveUp_${debt.id}'),
              tooltip: l10n.moveUp,
              visualDensity: VisualDensity.compact,
              onPressed: canMoveUp ? () => onMove!(-1) : null,
              icon: const Icon(Icons.arrow_upward_rounded),
            ),
            IconButton(
              key: Key('moveDown_${debt.id}'),
              tooltip: l10n.moveDown,
              visualDensity: VisualDensity.compact,
              onPressed: canMoveDown ? () => onMove!(1) : null,
              icon: const Icon(Icons.arrow_downward_rounded),
            ),
            ReorderableDragStartListener(
              index: dragIndex!,
              child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.drag_handle_rounded)),
            ),
          ],
        ],
      ),
    );
  }
}
