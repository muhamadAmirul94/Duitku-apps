import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/debt_providers.dart';
import '../../domain/advice.dart';
import '../../domain/debt.dart';
import '../../domain/payoff.dart';
import '../debt_visuals.dart';
import '../pay_debt_sheet.dart';

/// A titled block of the planner.
class PlannerSection extends StatelessWidget {
  const PlannerSection({super.key, required this.title, this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 24, 6, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
              ],
            ],
          ),
        ),
        child,
      ],
    );
  }
}

String strategyLabel(AppLocalizations l10n, PayoffStrategy s) => switch (s) {
  PayoffStrategy.avalanche => l10n.strategyAvalanche,
  PayoffStrategy.snowball => l10n.strategySnowball,
  PayoffStrategy.manual => l10n.strategyManual,
};

/// This month's recommendation from the saved plan: required payments, then extra.
class RecommendationCard extends ConsumerWidget {
  const RecommendationCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final advice = ref.watch(repaymentAdviceProvider);
    final strategy = ref.watch(debtOverviewProvider).value?.strategy ?? PayoffStrategy.avalanche;
    return PlannerSection(
      title: l10n.recommendationTitle,
      subtitle: l10n.recommendationSubtitle(strategyLabel(l10n, strategy)),
      child: Card(
        key: const Key('recommendationCard'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: switch (advice) {
            AsyncData(:final value) => _AdviceBody(advice: value),
            AsyncError() => Text(l10n.loadError, style: theme.textTheme.bodyMedium),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

class _AdviceBody extends StatelessWidget {
  const _AdviceBody({required this.advice});

  final RepaymentAdvice advice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final subtle = theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText);
    final extra = advice.extra;
    final target = advice.target;

    Widget payRow({
      required Key key,
      required DebtStatus status,
      required String detail,
      required int amountSen,
      required bool warn,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          DebtAvatar(kind: status.debt.kind, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(status.debt.name, style: theme.textTheme.titleSmall),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: warn ? context.finance.expense : context.finance.subtleText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: key,
            onPressed: () => showPayDebtSheet(
              context,
              status,
              amountSen: amountSen > 0 && amountSen <= status.outstandingSen ? amountSen : null,
            ),
            child: Text(l10n.recordDebtPaymentShort),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (advice.shortfallSen > 0)
          Container(
            key: const Key('shortfallWarning'),
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: theme.colorScheme.onErrorContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.recommendationShortfall(
                      Money.format(advice.shortfallSen),
                      RepaymentAdvisor.horizonDays,
                    ),
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ],
            ),
          ),
        Text(l10n.recommendationRequired, style: theme.textTheme.labelLarge),
        if (advice.required.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(l10n.recommendationNothingDue(RepaymentAdvisor.horizonDays), style: subtle),
          )
        else
          for (final (i, p) in advice.required.indexed)
            payRow(
              key: Key('requiredPay_${p.status.debt.id}_$i'),
              status: p.status,
              detail: [
                p.overdue
                    ? l10n.debtOverdueSince(shortDate(context, p.dueDate))
                    : shortDate(context, p.dueDate),
                if (p.amountSen > 0) Money.format(p.amountSen),
              ].join(' · '),
              amountSen: p.amountSen,
              warn: p.overdue,
            ),
        const Divider(height: 24),
        Text(l10n.recommendationExtra, style: theme.textTheme.labelLarge),
        if (extra != null)
          payRow(
            key: const Key('extraPay'),
            status: extra.status,
            detail: l10n.recommendationExtraDetail(Money.format(extra.amountSen)),
            amountSen: extra.amountSen,
            warn: false,
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              switch (advice.noExtraReason) {
                NoExtraReason.noBudget => l10n.recommendationNoBudget,
                NoExtraReason.allExcluded => l10n.recommendationAllExcluded,
                NoExtraReason.shortOfFunds => l10n.recommendationShortNoExtra,
                NoExtraReason.noRoom => l10n.recommendationNoRoom,
                null => l10n.recommendationNoBudget,
              },
              key: const Key('noExtraReason'),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        if (extra == null && target != null && advice.noExtraReason != NoExtraReason.allExcluded)
          Text(l10n.recommendationTarget(target.debt.name), style: subtle),
        const SizedBox(height: 12),
        Text(
          l10n.recommendationFunds(Money.format(advice.availableSen), Money.format(advice.essentialsSen)),
          style: subtle,
        ),
        const SizedBox(height: 4),
        Text(l10n.recommendationNeverPays, style: subtle),
      ],
    );
  }
}

/// Snowball, avalanche, your own order and minimums only, side by side.
class StrategyComparison extends StatelessWidget {
  const StrategyComparison({
    super.key,
    required this.comparison,
    required this.selected,
    required this.monthAt,
  });

  final PlanComparison comparison;
  final PayoffStrategy selected;
  final MonthKey Function(int index) monthAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cheapest = [comparison.avalanche, comparison.snowball, comparison.manual]
        .where((p) => p.finished)
        .map((p) => p.totalInterestSen)
        .fold<int?>(null, (a, b) => a == null || b < a ? b : a);

    Widget row(String label, PayoffResult plan, {bool isSelected = false, Key? key}) {
      final best = plan.finished && plan.totalInterestSen == cheapest && cheapest != null;
      return Container(
        key: key,
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(label, style: theme.textTheme.titleSmall),
                if (best)
                  Text(
                    l10n.comparisonLeastInterest,
                    style: theme.textTheme.labelSmall?.copyWith(color: context.finance.income),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              plan.finished
                  ? l10n.comparisonLine(
                      monthLabel(context, monthAt(plan.months - 1)),
                      Money.format(plan.totalInterestSen),
                    )
                  : l10n.notPaidOff,
              style: theme.textTheme.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      );
    }

    final extraCost = comparison.snowballExtraInterest();
    return Card(
      key: const Key('strategyComparison'),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row(
              l10n.strategyAvalanche,
              comparison.avalanche,
              isSelected: selected == PayoffStrategy.avalanche,
              key: const Key('compareAvalanche'),
            ),
            row(
              l10n.strategySnowball,
              comparison.snowball,
              isSelected: selected == PayoffStrategy.snowball,
              key: const Key('compareSnowball'),
            ),
            row(
              l10n.strategyManual,
              comparison.manual,
              isSelected: selected == PayoffStrategy.manual,
              key: const Key('compareManual'),
            ),
            row(l10n.comparisonMinimumOnly, comparison.minimumOnly, key: const Key('compareMinimum')),
            if (extraCost != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Text(
                  extraCost == 0 ? l10n.comparisonSame : l10n.comparisonSnowballCost(Money.format(extraCost)),
                  key: const Key('comparisonNote'),
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// When 25%, 50%, 75% and all of today's debt would be repaid.
class Milestones extends StatelessWidget {
  const Milestones({super.key, required this.plan, required this.startSen, required this.monthAt});

  static const percents = [25, 50, 75, 100];

  final PayoffResult plan;
  final int startSen;
  final MonthKey Function(int index) monthAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('milestones'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (final p in percents)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      p == 100 ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                      color: p == 100 ? context.finance.income : theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        p == 100 ? l10n.milestoneDebtFree : l10n.milestonePercent(p),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(switch (plan.milestone(startSen, p)) {
                      final i? => monthLabel(context, monthAt(i)),
                      null => l10n.notPaidOff,
                    }, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Total owed month by month: the chosen plan against minimum payments only.
class PayoffTimeline extends StatelessWidget {
  const PayoffTimeline({
    super.key,
    required this.plan,
    required this.minimumOnly,
    required this.startSen,
    required this.monthAt,
  });

  final PayoffResult plan;
  final PayoffResult minimumOnly;
  final int startSen;
  final MonthKey Function(int index) monthAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final finance = context.finance;
    final months = math.max(plan.balances.length, minimumOnly.finished ? minimumOnly.balances.length : 0);
    final end = months == 0 ? null : monthLabel(context, monthAt(months - 1));
    Widget legend(Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 4,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: theme.textTheme.bodySmall)),
      ],
    );

    return Card(
      key: const Key('payoffTimeline'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: plan.finished
                  ? l10n.timelineSemantics(
                      Money.format(startSen),
                      monthLabel(context, monthAt(plan.months - 1)),
                    )
                  : l10n.planNotFinished,
              child: SizedBox(
                height: 140,
                width: double.infinity,
                child: CustomPaint(
                  painter: _TimelinePainter(
                    startSen: startSen,
                    plan: plan.balances,
                    minimum: minimumOnly.balances,
                    months: months,
                    planColor: theme.colorScheme.primary,
                    minimumColor: finance.subtleText.withValues(alpha: 0.6),
                    gridColor: theme.colorScheme.outlineVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(monthLabel(context, monthAt(0)), style: theme.textTheme.bodySmall),
                const Spacer(),
                if (end != null) Text(end, style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                legend(theme.colorScheme.primary, l10n.timelineYourPlan),
                legend(finance.subtleText.withValues(alpha: 0.6), l10n.comparisonMinimumOnly),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  _TimelinePainter({
    required this.startSen,
    required this.plan,
    required this.minimum,
    required this.months,
    required this.planColor,
    required this.minimumColor,
    required this.gridColor,
  });

  final int startSen;
  final List<int> plan;
  final List<int> minimum;
  final int months;
  final Color planColor;
  final Color minimumColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), grid);
    if (startSen <= 0 || months <= 0) return;
    // Geometry only: amounts become doubles for drawing, never for labels.
    Path path(List<int> values) {
      final p = Path()..moveTo(0, 0);
      final n = math.min(values.length, months);
      for (var i = 0; i < n; i++) {
        final x = size.width * (i + 1) / months;
        final y = size.height * (1 - values[i].clamp(0, startSen) / startSen);
        p.lineTo(x, y);
      }
      return p;
    }

    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path(minimum), stroke(minimumColor, 2));
    canvas.drawPath(path(plan), stroke(planColor, 3));
  }

  @override
  bool shouldRepaint(_TimelinePainter old) =>
      old.plan != plan || old.minimum != minimum || old.planColor != planColor || old.months != months;
}

/// "What if I paid more each month?": the plan with a bigger extra amount.
class WhatIfCard extends StatefulWidget {
  const WhatIfCard({
    super.key,
    required this.debts,
    required this.strategy,
    required this.extraSen,
    required this.monthlySen,
    required this.monthAt,
  });

  static const percents = [10, 25, 50, 100];

  final List<PlanDebt> debts;
  final PayoffStrategy strategy;
  final int extraSen;

  /// Monthly payments across the plan's debts; the choices are shares of it.
  final int monthlySen;
  final MonthKey Function(int index) monthAt;

  @override
  State<WhatIfCard> createState() => _WhatIfCardState();
}

class _WhatIfCardState extends State<WhatIfCard> {
  int _percent = 25;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Integer maths, rounded up to a whole unit of the currency.
    final more = Money.roundUpToUnit((widget.monthlySen * _percent + 99) ~/ 100);
    final now = PayoffPlanner.simulate(widget.debts, strategy: widget.strategy, extraSen: widget.extraSen);
    final then = PayoffPlanner.simulate(
      widget.debts,
      strategy: widget.strategy,
      extraSen: widget.extraSen + more,
    );
    final savedMonths = now.months - then.months;
    final savedInterest = now.totalInterestSen - then.totalInterestSen;

    return Card(
      key: const Key('whatIfCard'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.whatIfQuestion, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in WhatIfCard.percents)
                  ChoiceChip(
                    key: Key('whatIf_$p'),
                    label: Text('+${Money.format(Money.roundUpToUnit((widget.monthlySen * p + 99) ~/ 100))}'),
                    selected: _percent == p,
                    onSelected: (_) => setState(() => _percent = p),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              then.finished
                  ? l10n.whatIfResult(
                      Money.format(more),
                      monthLabel(context, widget.monthAt(then.months - 1)),
                      Money.format(then.totalInterestSen),
                    )
                  : l10n.planNotFinishedLong,
              key: const Key('whatIfResult'),
              style: theme.textTheme.titleSmall,
            ),
            if (now.finished && then.finished && (savedMonths > 0 || savedInterest > 0)) ...[
              const SizedBox(height: 6),
              Text(
                l10n.whatIfSaves(
                  durationLabel(l10n, math.max(savedMonths, 0)),
                  Money.format(math.max(savedInterest, 0)),
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.income),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One payment in the repayment calendar.
@immutable
class CalendarEntry {
  const CalendarEntry({
    required this.status,
    required this.date,
    required this.amountSen,
    this.overdue = false,
  });

  final DebtStatus status;
  final DateTime date;
  final int? amountSen;
  final bool overdue;
}

/// Due dates of the open debts the user owes from today to the end of the month [months] ahead,
/// with missed ones first. Later amounts assume the usual payment and stop at what is owed.
List<CalendarEntry> repaymentCalendar(List<DebtStatus> debts, DateTime today, {int months = 2}) {
  final day = DateTime(today.year, today.month, today.day);
  final end = DateTime(day.year, day.month + months + 1);
  final overdue = <CalendarEntry>[];
  final upcoming = <CalendarEntry>[];
  for (final s in debts) {
    final due = s.due;
    final schedule = s.debt.schedule;
    if (!s.isOpen || s.debt.isLent || due == null || schedule == null) continue;
    if (due.isOverdue) {
      overdue.add(
        CalendarEntry(
          status: s,
          date: due.overdueSince!,
          amountSen: due.overdueSen > 0 ? due.overdueSen : null,
          overdue: true,
        ),
      );
    }
    final payment = s.debt.paymentSen;
    var left = s.outstandingSen - due.overdueSen;
    var i = math.max(schedule.lastIndexOnOrBefore(due.nextDue), 0);
    var first = true;
    while (left > 0) {
      final date = schedule.at(i++);
      if (date.isBefore(due.nextDue)) continue;
      if (!date.isBefore(end)) break;
      final amount = first ? due.nextAmountSen : (payment == null ? null : math.min(payment, left));
      upcoming.add(CalendarEntry(status: s, date: date, amountSen: amount));
      if (amount == null) {
        if (!first) break;
      } else {
        left -= amount;
      }
      first = false;
    }
  }
  overdue.sort((a, b) => a.date.compareTo(b.date));
  upcoming.sort((a, b) => a.date.compareTo(b.date));
  return [...overdue, ...upcoming];
}

/// Due dates for this month and the next two, grouped by month.
class RepaymentCalendar extends StatelessWidget {
  const RepaymentCalendar({super.key, required this.entries});

  final List<CalendarEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (entries.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.calendarEmpty, style: theme.textTheme.bodyMedium),
        ),
      );
    }
    final children = <Widget>[];
    String? group;
    for (final e in entries) {
      final label = e.overdue ? l10n.debtStateOverdue : monthLabel(context, AppDates.monthOf(e.date));
      if (label != group) {
        group = label;
        children.add(
          Padding(
            padding: EdgeInsets.fromLTRB(4, children.isEmpty ? 4 : 14, 4, 4),
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: e.overdue ? context.finance.expense : context.finance.subtleText,
              ),
            ),
          ),
        );
      }
      children.add(
        InkWell(
          onTap: () => context.push(Routes.debt(e.status.debt.id)),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    '${e.date.day}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: e.overdue ? context.finance.expense : null,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    e.status.debt.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                if (e.amountSen != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    Money.format(e.amountSen!),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return Card(
      key: const Key('repaymentCalendar'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );
  }
}

/// Repaid in each of the last six months, as bars.
class RepaidByMonth extends ConsumerWidget {
  const RepaidByMonth({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final months = ref.watch(repaidByMonthProvider).value;
    if (months == null) return const SizedBox(height: 80);
    final total = months.fold(0, (sum, m) => sum + m.$2);
    final largest = months.fold(0, (max, m) => m.$2 > max ? m.$2 : max);
    return Card(
      key: const Key('repaidByMonth'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (total == 0)
              Text(l10n.repaidByMonthEmpty, style: theme.textTheme.bodyMedium)
            else ...[
              for (final (month, sen) in months)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 84,
                        child: Text(monthLabel(context, month), style: theme.textTheme.bodySmall),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            // Geometry only.
                            value: largest == 0 ? 0 : sen / largest,
                            minHeight: 10,
                            color: context.finance.income,
                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        Money.format(sen),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                l10n.repaidByMonthTotal(Money.format(total)),
                key: const Key('repaidByMonthTotal'),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
