import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/net_worth.dart';

/// Net worth at each month end and today. Geometry in major units (display only); labels use
/// exact sen through [Money].
class NetWorthChart extends StatelessWidget {
  const NetWorthChart({super.key, required this.points});

  final List<NetWorthPoint> points;

  static double _units(int sen) => sen / 100;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final values = [for (final p in points) p.value.netSen];
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    var minY = _units(math.min(0, low));
    var maxY = _units(math.max(0, high));
    if (maxY - minY < 1) maxY = minY + 1;
    final pad = (maxY - minY) * 0.08;
    if (low < 0) minY -= pad;
    maxY += pad;
    final color = context.finance.income;
    final month = DateFormat.MMM(locale);
    final day = DateFormat.yMMMd(locale);
    final last = points.length - 1;
    final style = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: 9.5,
      color: context.finance.subtleText,
    );

    final chart = LineChart(
      duration: context.motion(const Duration(milliseconds: 400)),
      LineChartData(
        minX: 0,
        maxX: math.max(1, last).toDouble(),
        minY: minY,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(y: 0, color: context.finance.chartGrid, strokeWidth: 1.2, dashArray: [4, 4]),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 66,
              interval: (maxY - minY) / 2,
              getTitlesWidget: (v, meta) {
                if (v != meta.max && v != meta.min && v != (meta.max + meta.min) / 2) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(Money.formatCompact((v * 100).round()), style: style),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (v, meta) {
                final i = v.round();
                if (v != i.toDouble() || i < 0 || i > last) return const SizedBox.shrink();
                final step = math.max(1, (points.length / 4).ceil());
                if (i != last && (last - i) % step != 0) return const SizedBox.shrink();
                return SideTitleWidget(
                  meta: meta,
                  child: Text(month.format(points[i].date), style: style),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.navy900,
            tooltipBorderRadius: BorderRadius.circular(10),
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${day.format(points[s.x.round().clamp(0, last)].date)}\n',
                  const TextStyle(fontFamily: AppTheme.fontFamily, color: AppColors.navy200, fontSize: 11),
                  children: [
                    TextSpan(
                      text: Money.format(values[s.x.round().clamp(0, last)]),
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
            spots: [
              if (points.length == 1) FlSpot(0, _units(values.first)),
              for (var i = 0; i < points.length; i++)
                FlSpot(points.length == 1 ? 1 : i.toDouble(), _units(values[i])),
            ],
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 2.5,
            dotData: FlDotData(show: points.length <= 12),
            belowBarData: BarAreaData(
              show: true,
              applyCutOffY: true,
              cutOffY: 0,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color.withValues(alpha: 0.24), color.withValues(alpha: 0.02)],
              ),
            ),
            aboveBarData: BarAreaData(
              show: true,
              applyCutOffY: true,
              cutOffY: 0,
              color: context.finance.expense.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      label: l10n.netWorthChartLabel(
        day.format(points.first.date),
        Money.format(values.first),
        day.format(points.last.date),
        Money.format(values.last),
      ),
      child: ExcludeSemantics(child: SizedBox(height: 180, child: chart)),
    );
  }
}
