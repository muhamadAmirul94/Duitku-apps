import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../bills/domain/recurrence.dart';
import '../../../bills/presentation/bill_visuals.dart';
import '../../domain/debt.dart';
import '../debt_visuals.dart';

/// A debt in a list: what is left and how far it has been repaid.
class DebtTile extends StatelessWidget {
  const DebtTile({super.key, required this.status, this.onTap});

  final DebtStatus status;
  final VoidCallback? onTap;

  String _subtitle(AppLocalizations l10n) {
    final debt = status.debt;
    if (debt.isArchived) return l10n.debtStateArchived;
    if (status.isSettled) return l10n.debtSettled;
    final due = status.due;
    if (due != null && due.isOverdue) return l10n.debtStateOverdue;
    final payment = debt.paymentSen;
    if (debt.isLent || payment == null) return debt.kindLabel(l10n);
    final monthly = debt.frequency == Frequency.monthly && debt.interval == 1;
    final amount = monthly
        ? l10n.perMonth(Money.format(payment))
        : '${Money.format(payment)} · ${frequencyLabel(l10n, debt.frequency, debt.interval)}';
    if (due != null && due.daysUntilNext <= 14) return '$amount · ${dueWhenLabelL10n(l10n, due)}';
    final day = debt.dueDay;
    return day == null || !monthly ? amount : '$amount · ${l10n.dueDayShort(day)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final debt = status.debt;
    final original = debt.originalSen;
    final color = status.isSettled
        ? context.finance.subtleText
        : debt.isLent
        ? context.finance.income
        : theme.colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            DebtAvatar(kind: debt.kind),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    debt.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _subtitle(l10n),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Money.format(status.outstandingSen),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (original != null && !status.isSettled) ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 72,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: status.repaidSen / original,
                        minHeight: 5,
                        color: debt.isLent ? context.finance.income : theme.colorScheme.primary,
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
