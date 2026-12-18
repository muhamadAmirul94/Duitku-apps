import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../wallets/presentation/wallet_visuals.dart';
import '../../domain/money_transaction.dart';
import '../../domain/transaction_type.dart';
import '../category_visuals.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.showDate = true,
    this.showWallet = false,
  });

  final MoneyTransaction transaction;
  final VoidCallback? onTap;
  final bool showDate;
  final bool showWallet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final isIncome = transaction.type == TransactionType.income;
    final subtitleParts = [
      if (showDate) DateFormat.MMMd(locale).format(transaction.occurredAt),
      if (showWallet) transaction.wallet.label(l10n),
      if (transaction.note != null) transaction.note!,
    ];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            CategoryAvatar(category: transaction.category),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          transaction.category.label(l10n),
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (transaction.receiptCount > 0) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.receipt_long_rounded,
                          size: 14,
                          color: context.finance.subtleText,
                          semanticLabel: l10n.receiptAttached,
                        ),
                      ],
                    ],
                  ),
                  if (subtitleParts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              Money.format(transaction.signedSen, showPlusSign: true),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: isIncome ? context.finance.income : context.finance.expense,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
