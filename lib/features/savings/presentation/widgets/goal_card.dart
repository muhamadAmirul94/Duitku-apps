import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/goal.dart';
import '../savings_visuals.dart';

/// One line about where a goal stands this month, and its colour.
(String, Color?) goalStatusLine(BuildContext context, GoalStatus status) {
  final l10n = AppLocalizations.of(context);
  if (status.isReached) return (l10n.goalReached, context.finance.income);
  if (status.isOverdue) return (l10n.goalOverdue, context.finance.warning);
  final left = status.leftThisMonthSen;
  if (left == null) return (l10n.goalNoDate, null);
  if (left == 0) return (l10n.goalOnTrack, context.finance.income);
  return (l10n.goalSaveMoreThisMonth(Money.format(left)), null);
}

/// A goal with its progress, for the savings list.
class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.status, required this.onTap});

  final GoalStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final goal = status.goal;
    final color = goal.kind.color;
    final (line, lineColor) = goalStatusLine(context, status);
    final date = goal.targetDate;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SavingsAvatar(icon: goal.kind.icon, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.name,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          date == null ? goal.kind.label(l10n) : l10n.goalByDate(dayLabel(context, date)),
                          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${status.percent}%',
                    style: theme.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GoalProgressBar(fraction: status.fraction, color: color),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Money.format(status.savedSen),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    l10n.goalTargetOf(Money.format(status.targetSen)),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.finance.subtleText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                line,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: lineColor ?? context.finance.subtleText,
                  fontWeight: lineColor == null ? null : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
