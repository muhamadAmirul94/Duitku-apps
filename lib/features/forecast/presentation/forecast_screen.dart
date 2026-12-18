import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_controller.dart';
import '../application/forecast_providers.dart';
import '../domain/forecast.dart';
import 'forecast_chart.dart';

/// The expected balance for the next 30, 60 or 90 days, what is scheduled and how it is worked out.
class ForecastScreen extends ConsumerStatefulWidget {
  const ForecastScreen({super.key});

  @override
  ConsumerState<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends ConsumerState<ForecastScreen> {
  int _days = Forecast.horizons.first;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final forecast = ref.watch(forecastProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.forecastTitle)),
      body: forecast.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(forecastProvider)),
        data: (f) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            SegmentedButton<int>(
              key: const Key('forecastHorizon'),
              showSelectedIcon: false,
              segments: [
                for (final d in Forecast.horizons)
                  ButtonSegment(
                    value: d,
                    label: Text(l10n.forecastDays(d), key: Key('forecastDays_$d')),
                  ),
              ],
              selected: {_days},
              onSelectionChanged: (s) => setState(() => _days = s.first),
            ),
            const SizedBox(height: 16),
            _Summary(forecast: f, days: _days),
            const SizedBox(height: 16),
            _Scheduled(forecast: f, days: _days),
            const SizedBox(height: 16),
            _Everyday(baseline: f.baseline, days: _days),
            const SizedBox(height: 16),
            _InfoCard(title: l10n.forecastHowTitle, body: l10n.forecastHowBody),
          ],
        ),
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.forecast, required this.days});

  final Forecast forecast;
  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    final locale = Localizations.localeOf(context).toString();
    String money(int sen) => hidden ? Money.hidden : Money.format(sen);
    final end = forecast.balanceAt(days);
    final belowZero = forecast.firstBelowZero(days);
    final lowest = forecast.lowest(days);
    final date = DateFormat.MMMd(locale);

    Widget figure(String label, int sen, {Key? key}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
        const SizedBox(height: 2),
        Text(
          money(sen),
          key: key,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: sen < 0 ? context.finance.expense : null,
          ),
        ),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                figure(l10n.forecastToday, forecast.startSen),
                figure(l10n.forecastExpectedIn(days), end, key: const Key('forecastEnd')),
              ],
            ),
            if (!hidden) ...[const SizedBox(height: 16), ForecastChart(forecast: forecast, days: days)],
            const SizedBox(height: 12),
            if (belowZero != null)
              Container(
                key: const Key('forecastWarning'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.finance.expense.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: context.finance.expense),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l10n.forecastBelowZero(date.format(forecast.dateOf(belowZero))))),
                  ],
                ),
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_outline_rounded, color: context.finance.income),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.forecastStaysAbove(days))),
                ],
              ),
            if (!hidden) ...[
              const SizedBox(height: 8),
              Text(
                l10n.forecastLowest(Money.format(lowest.sen), date.format(forecast.dateOf(lowest.day))),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Scheduled extends ConsumerWidget {
  const _Scheduled({required this.forecast, required this.days});

  final Forecast forecast;
  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    final locale = Localizations.localeOf(context).toString();
    final flows = forecast.flowsWithin(days);
    String money(int sen) => hidden ? Money.hidden : Money.format(sen);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.forecastScheduled, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            if (flows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.forecastScheduledEmpty,
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
              )
            else ...[
              Text(
                l10n.forecastScheduledTotals(
                  money(forecast.scheduledInSen(days)),
                  money(forecast.scheduledOutSen(days)),
                ),
                key: const Key('forecastTotals'),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
              for (final f in flows)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(switch (f.source) {
                    FlowSource.income => Icons.south_west_rounded,
                    FlowSource.debt => Icons.account_balance_outlined,
                    FlowSource.bill => Icons.receipt_long_outlined,
                  }, color: f.isIncome ? context.finance.income : context.finance.subtleText),
                  title: Text(f.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    f.overdue ? l10n.forecastOverdue : DateFormat.yMMMd(locale).format(f.date),
                    style: f.overdue ? TextStyle(color: context.finance.expense) : null,
                  ),
                  trailing: Text(
                    hidden ? Money.hidden : Money.format(f.signedSen, showPlusSign: true),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: f.isIncome ? context.finance.income : null,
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

class _Everyday extends ConsumerWidget {
  const _Everyday({required this.baseline, required this.days});

  final EverydayFlow baseline;
  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    String money(int sen) => hidden ? Money.hidden : Money.format(sen);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.forecastEveryday, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (!baseline.isAvailable)
              Text(l10n.forecastNoBaseline, style: theme.textTheme.bodyMedium)
            else ...[
              _Row(label: l10n.forecastDailySpend, value: money(baseline.spendOver(1))),
              _Row(label: l10n.forecastDailyIncome, value: money(baseline.incomeOver(1))),
              _Row(
                label: l10n.forecastDays(days),
                value: money(baseline.incomeOver(days) - baseline.spendOver(days)),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.forecastBaselineNote(baseline.days),
                style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 20, color: context.finance.subtleText),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 8),
            Text(body, style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText)),
          ],
        ),
      ),
    );
  }
}
