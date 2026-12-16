import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/bill_providers.dart';
import '../pay_bill_sheet.dart';
import 'bill_tile.dart';

/// Dashboard card: overdue bills and those due in the next week, or an
/// invitation to add bills.
class UpcomingBillsCard extends ConsumerWidget {
  const UpcomingBillsCard({super.key});

  static const _maxItems = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(billOverviewProvider).value;
    if (overview == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (overview.isEmpty) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          onTap: () => context.push(Routes.newBill()),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.event_repeat_rounded, color: theme.colorScheme.onTertiaryContainer),
          ),
          title: Text(l10n.billsCtaTitle, style: theme.textTheme.titleSmall),
          subtitle: Text(l10n.billsCtaBody),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      );
    }

    final attention = overview.attention;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: l10n.upcomingBills,
              action: l10n.seeAll,
              onAction: () => context.push(Routes.bills),
            ),
            if (attention.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  l10n.nothingDueSoon,
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
              )
            else
              for (final b in attention.take(_maxItems))
                BillTile(
                  bill: b,
                  today: overview.today,
                  onTap: () => context.push(Routes.editBill(b.id)),
                  onPay: () => showPayBillSheet(context, b),
                ),
          ],
        ),
      ),
    );
  }
}
