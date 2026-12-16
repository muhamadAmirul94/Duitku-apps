import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../transactions/presentation/category_visuals.dart';
import '../../domain/bill.dart';
import '../bill_visuals.dart';

/// A bill in a list: name, when it is due, how often, and its amount. With
/// [onPay], a Pay (or Receive) button is shown.
class BillTile extends StatelessWidget {
  const BillTile({super.key, required this.bill, required this.today, this.onTap, this.onPay});

  final Bill bill;
  final DateTime today;
  final VoidCallback? onTap;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final amountColor = bill.isIncome ? context.finance.income : theme.colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Opacity(
              opacity: bill.isActive ? 1 : 0.5,
              child: CategoryAvatar(category: bill.category),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bill.name,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    bill.isActive ? bill.dueLabel(context, today) : bill.repeatLabel(l10n),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: bill.isActive ? bill.dueColor(context, today) : context.finance.subtleText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (bill.isActive)
                    Text(
                      bill.repeatLabel(l10n),
                      maxLines: 1,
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
                  bill.isIncome
                      ? Money.format(bill.amountSen, showPlusSign: true)
                      : Money.format(bill.amountSen),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (onPay != null) ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 32,
                    child: FilledButton.tonal(
                      onPressed: onPay,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      child: Text(bill.isIncome ? l10n.receiveAction : l10n.payAction),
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
