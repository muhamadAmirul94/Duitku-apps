import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/transfer.dart';
import '../wallet_visuals.dart';

/// A transfer in a list. With [walletId], the amount is signed for that
/// wallet; otherwise it is shown unsigned because the total does not change.
class TransferTile extends StatelessWidget {
  const TransferTile({super.key, required this.transfer, this.walletId, this.onTap, this.showDate = true});

  final Transfer transfer;
  final int? walletId;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final subtitleParts = [
      if (showDate) DateFormat.MMMd(locale).format(transfer.occurredAt),
      transfer.note ?? l10n.transferLabel,
    ];
    final amount = walletId == null
        ? Money.format(transfer.amountSen)
        : Money.format(transfer.signedFor(walletId!), showPlusSign: true);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(44 * 0.32),
              ),
              child: Icon(Icons.swap_horiz_rounded, color: theme.colorScheme.onSecondaryContainer, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${transfer.from.label(l10n)} → ${transfer.to.label(l10n)}',
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              amount,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
