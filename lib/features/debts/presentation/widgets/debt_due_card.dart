import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/debt.dart';
import '../debt_visuals.dart';

/// The next payment of a debt and, when one was missed, what is overdue.
class DebtDueCard extends StatelessWidget {
  const DebtDueCard({super.key, required this.status});

  final DebtStatus status;

  @override
  Widget build(BuildContext context) {
    final due = status.due;
    if (due == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final next = due.nextAmountSen;
    final overdueColor = context.finance.expense;

    return Card(
      key: const Key('debtDueCard'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (due.isOverdue) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded, color: overdueColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.debtOverdueSince(shortDate(context, due.overdueSince!)),
                          key: const Key('debtOverdueText'),
                          style: theme.textTheme.titleSmall?.copyWith(color: overdueColor),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          due.overdueSen > 0
                              ? l10n.debtOverdueAmount(Money.format(due.overdueSen), due.overdueCount)
                              : l10n.debtOverdueCount(due.overdueCount),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
            ],
            Row(
              children: [
                Icon(Icons.event_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.debtNextPayment,
                        style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        due.daysUntilNext > 14
                            ? shortDate(context, due.nextDue)
                            : '${dueWhenLabelL10n(l10n, due)} · ${shortDate(context, due.nextDue)}',
                        key: const Key('debtNextDueText'),
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
                if (next != null && next > 0) ...[
                  const SizedBox(width: 12),
                  Text(
                    Money.format(next),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
