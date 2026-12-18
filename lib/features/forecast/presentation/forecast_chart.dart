import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/forecast.dart';

/// The expected balance for the next [days] days, with the zero line. Geometry uses major units
/// (display only); every label uses exact sen through [Money].
class ForecastChart extends StatelessWidget {
  const ForecastChart({super.key, required this.forecast, required this.days, this.compact = false});

  final Forecast forecast;
  final int days;

  /// A small sparkline without axes or touch, for the Home card.
  final bool compact;

  static double _units(int sen) => sen / 100;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final values = forecast.balances.sublist(0, days + 1);
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    var minY = _units(math.min(0, low));
    var maxY = _units(math.max(0, high));
    if (maxY - minY < 1) maxY = minY + 1;
    final pad = (maxY - minY) * 0.08;
    minY -= low < 0 ? pad : 0;
    maxY += pad;
    final positive = context.finance.income;
    final negative = context.finance.expense;
    final dateFormat = DateFormat.MMMd(locale);

    final chart = LineChart(
      duration: context.motion(const Duration(milliseconds: 400)),
      LineChartData(
        minX: 0,
        maxX: days.toDouble(),
        minY: minY,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(y: 0, color: context.finance.chartGrid, strokeWidth: 1.2, dashArray: [4, 4]),
          ],
        ),
        titlesData: compact
            ? const FlTitlesData(show: false)
            : FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 54,
                    interval: (maxY - minY) / 2,
                    getTitlesWidget: (v, meta) {
                      if (v != meta.max && v != meta.min && v != (meta.max + meta.min) / 2) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          Money.formatCompact((v * 100).round()),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 9.5,
                            color: context.finance.subtleText,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: days / 3,
                    getTitlesWidget: (v, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        dateFormat.format(forecast.dateOf(v.round())),
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 9.5,
                          color: context.finance.subtleText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        lineTouchData: compact
            ? const LineTouchData(enabled: false)
            : LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => AppColors.navy900,
                  tooltipBorderRadius: BorderRadius.circular(10),
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        '${dateFormat.format(forecast.dateOf(s.x.round()))}\n',
                        const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          color: AppColors.navy200,
                          fontSize: 11,
                        ),
                        children: [
                          TextSpan(
                            text: Money.format(values[s.x.round().clamp(0, days)]),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i <= days; i++) FlSpot(i.toDouble(), _units(values[i]))],
            isCurved: false,
            color: positive,
            barWidth: compact ? 2 : 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              applyCutOffY: true,
              cutOffY: 0,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [positive.withValues(alpha: 0.24), positive.withValues(alpha: 0.02)],
              ),
            ),
            aboveBarData: BarAreaData(
              show: true,
              applyCutOffY: true,
              cutOffY: 0,
              color: negative.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      label: l10n.forecastChartLabel(days, Money.format(values.first), Money.format(values.last)),
      child: ExcludeSemantics(
        child: SizedBox(height: compact ? 56 : 190, child: chart),
      ),
    );
  }
}
