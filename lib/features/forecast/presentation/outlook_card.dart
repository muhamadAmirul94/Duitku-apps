import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/settings_controller.dart';
import '../application/forecast_providers.dart';
import 'forecast_chart.dart';
import 'health_text.dart';

/// Home card: the expected balance in 30 days, a warning if it may go below zero, and the health
/// score. Hidden until there is something to forecast.
class OutlookCard extends ConsumerWidget {
  const OutlookCard({super.key});

  static const _days = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecast = ref.watch(forecastProvider).value;
    final health = ref.watch(healthScoreProvider).value;
    if (forecast == null || (!forecast.baseline.isAvailable && forecast.flows.isEmpty)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    final locale = Localizations.localeOf(context).toString();
    final end = forecast.balanceAt(_days);
    final belowZero = forecast.firstBelowZero(_days);
    final lowest = forecast.lowest(_days);
    final score = health?.total;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        key: const Key('outlookCard'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: SectionHeader(
                  title: l10n.outlookTitle,
                  action: l10n.outlookForecast,
                  onAction: () => context.push(Routes.forecast),
                ),
              ),
              InkWell(
                key: const Key('outlookForecast'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.push(Routes.forecast),
                child: Padding(
                  padding: const EdgeInsets.only(right: 6, bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.forecastExpectedIn(_days),
                        style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hidden ? Money.hidden : Money.format(end),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: end < 0 ? context.finance.expense : null,
                        ),
                      ),
                      if (!hidden) ...[
                        const SizedBox(height: 8),
                        ForecastChart(forecast: forecast, days: _days, compact: true),
                      ],
                      const SizedBox(height: 8),
                      if (belowZero != null)
                        _Note(
                          icon: Icons.warning_amber_rounded,
                          color: context.finance.expense,
                          text: l10n.forecastBelowZero(
                            DateFormat.MMMd(locale).format(forecast.dateOf(belowZero)),
                          ),
                        )
                      else if (!hidden)
                        _Note(
                          icon: Icons.trending_flat_rounded,
                          color: context.finance.subtleText,
                          text: l10n.forecastLowest(
                            Money.format(lowest.sen),
                            DateFormat.MMMd(locale).format(forecast.dateOf(lowest.day)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 8),
              ListTile(
                key: const Key('outlookHealth'),
                contentPadding: const EdgeInsets.only(right: 6),
                leading: Icon(
                  Icons.monitor_heart_outlined,
                  color: score == null ? context.finance.subtleText : healthColor(context, score),
                ),
                title: Text(l10n.healthScoreShort),
                subtitle: Text(
                  score == null
                      ? l10n.outlookHealthNeedsData
                      : '${l10n.healthScoreOf(score)} · ${l10n.band(health!.band!)}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.health),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color)),
        ),
      ],
    );
  }
}
