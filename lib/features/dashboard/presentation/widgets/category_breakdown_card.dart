import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../transactions/domain/finance_summary.dart';
import '../../../transactions/presentation/category_visuals.dart';

/// Donut chart of this month's spending per category. Tapping a slice or a
/// legend row highlights it and shows its amount in the centre.
class CategoryBreakdownCard extends StatefulWidget {
  const CategoryBreakdownCard({super.key, required this.totals});

  final List<CategoryTotal> totals;

  @override
  State<CategoryBreakdownCard> createState() => _CategoryBreakdownCardState();
}

class _CategoryBreakdownCardState extends State<CategoryBreakdownCard> {
  int? _selected;

  static const _maxLegend = 5;

  @override
  void didUpdateWidget(covariant CategoryBreakdownCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selected != null && _selected! >= widget.totals.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final totals = widget.totals;
    final sum = totals.fold<int>(0, (s, t) => s + t.totalSen);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: l10n.spendingByCategory),
            if (totals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    l10n.noSpendingThisMonth,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      duration: const Duration(milliseconds: 400),
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 58,
                        startDegreeOffset: -90,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            if (!event.isInterestedForInteractions) return;
                            final index = response?.touchedSection?.touchedSectionIndex ?? -1;
                            if (index >= 0) setState(() => _selected = index);
                          },
                        ),
                        sections: [
                          for (var i = 0; i < totals.length; i++)
                            PieChartSectionData(
                              value: totals[i].totalSen.toDouble(),
                              color: totals[i].category.color,
                              radius: _selected == i ? 30 : 22,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    _Centre(
                      label: _selected == null ? l10n.expense : totals[_selected!].category.label(l10n),
                      sen: _selected == null ? sum : totals[_selected!].totalSen,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < totals.length && i < _maxLegend; i++)
                _LegendRow(
                  total: totals[i],
                  percent: totals[i].totalSen * 100 ~/ sum,
                  selected: _selected == i,
                  onTap: () => setState(() => _selected = _selected == i ? null : i),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Centre extends StatelessWidget {
  const _Centre({required this.label, required this.sen});

  final String label;
  final int sen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 108,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(Money.format(sen), style: theme.textTheme.titleMedium),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.total, required this.percent, required this.selected, required this.onTap});

  final CategoryTotal total;
  final int percent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? total.category.color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CategoryAvatar(category: total.category, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(total.category.label(l10n), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: percent / 100,
                      minHeight: 5,
                      color: total.category.color,
                      backgroundColor: context.finance.chartGrid,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Money.format(total.totalSen), style: theme.textTheme.titleSmall),
                Text(
                  '$percent%',
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
