import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/report.dart';

/// Chart geometry is in major units (display only); every label uses exact
/// sen through [Money].
double _units(int sen) => sen / 100;

const _tooltipLabel = TextStyle(fontFamily: AppTheme.fontFamily, color: AppColors.navy200, fontSize: 11);

TextStyle _tooltipValue(Color color) =>
    TextStyle(fontFamily: AppTheme.fontFamily, color: color, fontWeight: FontWeight.w800, fontSize: 12);

String _bucketTitle(ReportBucket b, ReportGranularity g, String locale) => g == ReportGranularity.day
    ? DateFormat.MMMd(locale).format(b.start)
    : DateFormat.yMMM(locale).format(b.start);

/// Bottom axis labels: about six evenly spaced ones.
Widget _bottomTitle(
  BuildContext context,
  double value,
  TitleMeta meta,
  List<ReportBucket> buckets,
  ReportGranularity g,
) {
  final i = value.toInt();
  if (i < 0 || i >= buckets.length || value != i.toDouble()) return const SizedBox.shrink();
  final step = math.max(1, (buckets.length / 6).ceil());
  if (i % step != 0) return const SizedBox.shrink();
  final locale = Localizations.localeOf(context).toString();
  final start = buckets[i].start;
  final text = g == ReportGranularity.day
      ? DateFormat.d(locale).format(start)
      : buckets.length > 12 && start.month == 1
      ? DateFormat.y(locale).format(start)
      : DateFormat.MMM(locale).format(start);
  return SideTitleWidget(
    meta: meta,
    child: Text(
      text,
      style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 10.5, color: context.finance.subtleText),
    ),
  );
}

Widget _leftTitle(BuildContext context, double value, TitleMeta meta) {
  if (value == meta.min && value == 0) return const SizedBox.shrink();
  if (value != meta.max && value != meta.min && value != 0 && value != (meta.max + meta.min) / 2) {
    return const SizedBox.shrink();
  }
  return SideTitleWidget(
    meta: meta,
    child: Text(
      Money.formatCompact((value * 100).round()),
      style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 9.5, color: context.finance.subtleText),
    ),
  );
}

/// Income and spending side by side for each day or month.
class IncomeExpenseChart extends StatelessWidget {
  const IncomeExpenseChart({
    super.key,
    required this.report,
    this.showIncome = true,
    this.showExpense = true,
  });

  final Report report;
  final bool showIncome;
  final bool showExpense;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final buckets = report.buckets;
    final g = report.granularity;
    var maxSen = 0;
    for (final b in buckets) {
      if (showIncome) maxSen = math.max(maxSen, b.incomeSen);
      if (showExpense) maxSen = math.max(maxSen, b.expenseSen);
    }
    final maxY = maxSen == 0 ? 1.0 : _units(maxSen) * 1.15;
    final series = (showIncome ? 1 : 0) + (showExpense ? 1 : 0);
    // Rods share the width; thinner when there are many days.
    final rodWidth = (220 / (buckets.length * series)).clamp(2.0, 12.0);
    final income = context.finance.income;
    final expense = context.finance.expense;

    return SizedBox(
      height: 190,
      child: BarChart(
        duration: const Duration(milliseconds: 400),
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY / 2,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: context.finance.chartGrid, strokeWidth: 1, dashArray: [4, 4]),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 54,
                interval: maxY / 2,
                getTitlesWidget: (v, m) => _leftTitle(context, v, m),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, m) => _bottomTitle(context, v, m, buckets, g),
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.navy900,
              tooltipBorderRadius: BorderRadius.circular(10),
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItem: (group, _, rod, rodIndex) {
                final b = buckets[group.x];
                final isIncome = showIncome && rodIndex == 0;
                return BarTooltipItem(
                  '${_bucketTitle(b, g, locale)}\n',
                  _tooltipLabel,
                  children: [
                    TextSpan(
                      text: Money.format(isIncome ? b.incomeSen : b.expenseSen),
                      style: _tooltipValue(isIncome ? AppColors.emerald300 : const Color(0xFFFDA4AF)),
                    ),
                  ],
                );
              },
            ),
          ),
          barGroups: [
            for (var i = 0; i < buckets.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 2,
                barRods: [
                  if (showIncome)
                    BarChartRodData(
                      toY: _units(buckets[i].incomeSen),
                      width: rodWidth,
                      color: income,
                      borderRadius: BorderRadius.circular(rodWidth / 3),
                    ),
                  if (showExpense)
                    BarChartRodData(
                      toY: _units(buckets[i].expenseSen),
                      width: rodWidth,
                      color: expense,
                      borderRadius: BorderRadius.circular(rodWidth / 3),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Running net (income minus spending) across the period.
class CashFlowChart extends StatelessWidget {
  const CashFlowChart({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final buckets = report.buckets;
    final flow = report.cashFlow;
    final g = report.granularity;
    final lowest = flow.fold<int>(0, math.min);
    final highest = flow.fold<int>(0, math.max);
    final span = math.max(1, highest - lowest);
    final pad = _units(span) * 0.1;
    final minY = lowest == 0 ? 0.0 : _units(lowest) - pad;
    final maxY = highest == 0 ? (lowest == 0 ? 1.0 : pad) : _units(highest) + pad;
    final positive = (flow.isEmpty ? 0 : flow.last) >= 0;
    final color = positive ? context.finance.income : context.finance.expense;

    return SizedBox(
      height: 170,
      child: LineChart(
        duration: const Duration(milliseconds: 400),
        LineChartData(
          minY: minY,
          maxY: maxY,
          minX: 0,
          maxX: math.max(1, buckets.length - 1).toDouble(),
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
                reservedSize: 54,
                interval: (maxY - minY) / 2,
                getTitlesWidget: (v, m) => _leftTitle(context, v, m),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 1,
                getTitlesWidget: (v, m) => _bottomTitle(context, v, m, buckets, g),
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
                    '${_bucketTitle(buckets[s.x.toInt().clamp(0, flow.length - 1)], g, locale)}\n',
                    _tooltipLabel,
                    children: [
                      TextSpan(
                        text: Money.format(flow[s.x.toInt().clamp(0, flow.length - 1)], showPlusSign: true),
                        style: _tooltipValue(Colors.white),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                if (flow.length == 1) FlSpot(0, _units(flow.first)),
                for (var i = 0; i < flow.length; i++)
                  FlSpot(flow.length == 1 ? 1 : i.toDouble(), _units(flow[i])),
              ],
              isCurved: true,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                applyCutOffY: true,
                cutOffY: 0,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.02)],
                ),
              ),
              aboveBarData: BarAreaData(
                show: true,
                applyCutOffY: true,
                cutOffY: 0,
                color: context.finance.expense.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
