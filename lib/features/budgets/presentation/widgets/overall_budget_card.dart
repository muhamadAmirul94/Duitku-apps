import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/budget.dart';
import 'budget_visuals.dart';

/// Hero card for the overall monthly budget with a progress ring.
class OverallBudgetCard extends StatelessWidget {
  const OverallBudgetCard({super.key, required this.status, required this.today, this.onTap});

  final BudgetStatus status;
  final DateTime today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = status.level.color(context);
    final perDay = status.dailyAllowanceSen(today);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: status.progress),
                          duration: context.motion(const Duration(milliseconds: 800)),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) => SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: value,
                              strokeWidth: 9,
                              strokeCap: StrokeCap.round,
                              color: color,
                              backgroundColor: context.finance.chartGrid,
                            ),
                          ),
                        ),
                        Text(
                          '${status.percentUsed}%',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.overallBudget, style: theme.textTheme.titleMedium),
                        Text(
                          l10n.overallBudgetSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            budgetRemainingText(l10n, status),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: status.remainingSen < 0 ? context.finance.expense : null,
                            ),
                          ),
                        ),
                        Text(
                          l10n.budgetSpentOf(Money.format(status.spentSen), Money.format(status.limitSen)),
                          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (status.level != BudgetLevel.onTrack || perDay != null || status.carrySen != 0)
                const SizedBox(height: 14),
              if (status.level != BudgetLevel.onTrack) BudgetLevelChip(level: status.level),
              if (perDay != null) ...[
                const SizedBox(height: 8),
                _InfoLine(
                  icon: Icons.today_rounded,
                  text: l10n.budgetPerDay(Money.format(perDay), status.daysLeftInMonth(today)),
                ),
              ],
              if (status.carrySen != 0) ...[
                const SizedBox(height: 6),
                _InfoLine(
                  icon: Icons.redo_rounded,
                  text: status.carrySen > 0
                      ? l10n.budgetCarry(Money.format(status.carrySen))
                      : l10n.budgetCarryNegative(Money.format(-status.carrySen)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: context.finance.subtleText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
        ),
      ],
    );
  }
}
