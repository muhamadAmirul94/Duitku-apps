import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../transactions/domain/finance_summary.dart';

/// Interactive bar chart of daily spending. Tap a bar to see its amount.
class WeeklySpendingCard extends StatelessWidget {
  const WeeklySpendingCard({super.key, required this.days});

  final List<DailyTotal> days;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final maxSen = days.fold<int>(0, (m, d) => d.expenseSen > m ? d.expenseSen : m);
    final totalSen = days.fold<int>(0, (s, d) => s + d.expenseSen);
    // Chart geometry is in ringgit (display only); labels use exact sen.
    final maxY = maxSen == 0 ? 1.0 : maxSen / 100 * 1.2;
    final barColor = theme.colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: l10n.last7Days),
            Text(
              Money.format(totalSen),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 16),
            if (totalSen == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    l10n.noSpendingThisWeek,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            else
              SizedBox(
                height: 170,
                child: BarChart(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  BarChartData(
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      horizontalInterval: maxY / 4,
                      getDrawingHorizontalLine: (_) =>
                          FlLine(color: context.finance.chartGrid, strokeWidth: 1, dashArray: [4, 4]),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final i = value.toInt();
                            if (i < 0 || i >= days.length) return const SizedBox.shrink();
                            final isToday = i == days.length - 1;
                            return SideTitleWidget(
                              meta: meta,
                              child: Text(
                                DateFormat.E(locale).format(days[i].day),
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 11,
                                  fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                                  color: isToday ? theme.colorScheme.onSurface : context.finance.subtleText,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppColors.navy900,
                        tooltipBorderRadius: BorderRadius.circular(10),
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                          '${DateFormat.MMMd(locale).format(days[group.x].day)}\n',
                          const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            color: AppColors.navy200,
                            fontSize: 11,
                          ),
                          children: [
                            TextSpan(
                              text: Money.format(days[group.x].expenseSen),
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < days.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: days[i].expenseSen / 100,
                              width: 18,
                              borderRadius: BorderRadius.circular(6),
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: i == days.length - 1
                                    ? [AppColors.emerald600, AppColors.emerald400]
                                    : [barColor.withValues(alpha: 0.45), barColor.withValues(alpha: 0.7)],
                              ),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: maxY,
                                color: context.finance.chartGrid.withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
