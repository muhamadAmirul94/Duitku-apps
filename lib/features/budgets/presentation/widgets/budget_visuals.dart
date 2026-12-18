import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../transactions/presentation/category_visuals.dart';
import '../../domain/budget.dart';
import '../../../../core/widgets/motion.dart';

extension BudgetLevelVisuals on BudgetLevel {
  Color color(BuildContext context) => switch (this) {
    BudgetLevel.onTrack => context.finance.income,
    BudgetLevel.warning => context.finance.warning,
    BudgetLevel.over => context.finance.expense,
  };

  String label(AppLocalizations l10n) => switch (this) {
    BudgetLevel.onTrack => l10n.statusOnTrack,
    BudgetLevel.warning => l10n.statusWarning,
    BudgetLevel.over => l10n.statusOver,
  };

  IconData get icon => switch (this) {
    BudgetLevel.onTrack => Icons.check_circle_rounded,
    BudgetLevel.warning => Icons.error_rounded,
    BudgetLevel.over => Icons.warning_rounded,
  };
}

extension BudgetNames on Budget {
  String title(AppLocalizations l10n) => category?.label(l10n) ?? l10n.overallBudget;
}

/// "RM 120.00 left" or "RM 15.00 over".
String budgetRemainingText(AppLocalizations l10n, BudgetStatus s) => s.remainingSen >= 0
    ? l10n.budgetLeft(Money.format(s.remainingSen))
    : l10n.budgetOverBy(Money.format(-s.remainingSen));

/// Animated progress bar coloured by budget level.
class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({super.key, required this.status, this.height = 8});

  final BudgetStatus status;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: status.progress),
        duration: context.motion(const Duration(milliseconds: 700)),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => LinearProgressIndicator(
          value: value,
          minHeight: height,
          color: status.level.color(context),
          backgroundColor: context.finance.chartGrid,
        ),
      ),
    );
  }
}

/// Small coloured pill showing the level, e.g. "Almost at limit".
class BudgetLevelChip extends StatelessWidget {
  const BudgetLevelChip({super.key, required this.level});

  final BudgetLevel level;

  @override
  Widget build(BuildContext context) {
    final color = level.color(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(level.icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            level.label(AppLocalizations.of(context)),
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// One budget row: icon, name, level, progress and amounts.
class BudgetTile extends StatelessWidget {
  const BudgetTile({super.key, required this.status, this.onTap});

  final BudgetStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final category = status.budget.category;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            if (category != null)
              CategoryAvatar(category: category, size: 40)
            else
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          status.budget.title(l10n),
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        budgetRemainingText(l10n, status),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: status.remainingSen < 0
                              ? context.finance.expense
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  BudgetProgressBar(status: status, height: 6),
                  const SizedBox(height: 6),
                  // Wraps onto two lines on narrow screens instead of truncating.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        l10n.budgetSpentOf(Money.format(status.spentSen), Money.format(status.limitSen)),
                        style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                      ),
                      if (status.level != BudgetLevel.onTrack) BudgetLevelChip(level: status.level),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
