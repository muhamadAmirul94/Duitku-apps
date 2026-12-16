import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../application/receipt_providers.dart';
import '../domain/receipt.dart';

/// How much space receipt photos use, and ways to free it. Deleting
/// receipts never deletes the transactions.
class ReceiptStorageScreen extends ConsumerWidget {
  const ReceiptStorageScreen({super.key});

  Future<void> _deleteOlder(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final months = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.receiptDeleteOlderTitle),
        children: [
          for (final m in const [3, 6, 12, 24])
            SimpleDialogOption(
              key: Key('olderThan_$m'),
              onPressed: () => Navigator.pop(context, m),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(m < 12 ? l10n.receiptOlderMonths(m) : l10n.receiptOlderYears(m ~/ 12)),
              ),
            ),
        ],
      ),
    );
    if (months == null || !context.mounted) return;
    final now = ref.read(clockProvider)();
    final cutoff = DateTime(now.year, now.month - months, now.day);
    final messenger = ScaffoldMessenger.of(context);
    final count = await ref.read(receiptActionsProvider).deleteOlderThan(cutoff);
    messenger.showMessage(l10n.receiptsDeleted(count));
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.receiptDeleteAllTitle),
        content: Text(l10n.receiptDeleteAllBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('confirmDeleteReceipts'),
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final count = await ref.read(receiptActionsProvider).deleteAll();
    messenger.showMessage(l10n.receiptsDeleted(count));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final usage = ref.watch(receiptUsageProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.receiptStorageTitle)),
      body: usage.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(receiptUsageProvider)),
        data: (u) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.receipt_long_rounded, color: theme.colorScheme.onPrimaryContainer),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            key: const Key('receiptUsage'),
                            formatBytes(u.totalBytes),
                            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            l10n.receiptCount(u.count),
                            style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                          ),
                          if (u.oldest != null)
                            Text(
                              l10n.receiptOldest(DateFormat.yMMMd(locale).format(u.oldest!)),
                              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    key: const Key('deleteOlderReceipts'),
                    enabled: u.count > 0,
                    leading: const Icon(Icons.auto_delete_outlined),
                    title: Text(l10n.receiptDeleteOlder),
                    subtitle: Text(l10n.receiptDeleteOlderHint),
                    onTap: () => _deleteOlder(context, ref),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('deleteAllReceipts'),
                    enabled: u.count > 0,
                    leading: Icon(
                      Icons.delete_sweep_outlined,
                      color: u.count > 0 ? theme.colorScheme.error : null,
                    ),
                    title: Text(
                      l10n.receiptDeleteAll,
                      style: u.count > 0 ? TextStyle(color: theme.colorScheme.error) : null,
                    ),
                    onTap: () => _deleteAll(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: context.finance.subtleText),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.receiptStorageNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.finance.subtleText,
                        height: 1.4,
                      ),
                    ),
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
