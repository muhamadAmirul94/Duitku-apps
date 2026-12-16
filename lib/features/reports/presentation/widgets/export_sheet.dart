import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/security/away_guard.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../dashboard/application/dashboard_providers.dart';
import '../../../premium/application/premium_controller.dart';
import '../../../premium/presentation/premium_sheets.dart';
import '../../application/csv_export.dart';
import '../../application/export_delivery.dart';
import '../../application/pdf_export.dart';
import '../../domain/report.dart';
import '../report_labels.dart';

enum ExportFormat { csv, pdf }

/// Asks how to export [report], builds the file and hands it to the share
/// sheet or the system save dialog.
Future<void> showExportSheet(
  BuildContext context,
  WidgetRef ref, {
  required Report report,
  String? walletName,
}) async {
  final choice = await showModalBottomSheet<(ExportFormat, bool)>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _ExportSheet(report: report, premium: ref.read(isPremiumProvider)),
  );
  if (choice == null || !context.mounted) return;
  final (format, save) = choice;
  // PDF reports are Premium; a free user can earn one with a rewarded ad.
  final paidWithCredit = format == ExportFormat.pdf && !ref.read(isPremiumProvider);
  if (paidWithCredit && (await ref.read(usageProvider.future)).pdfCredits <= 0) {
    if (!context.mounted || !await showPdfLockedSheet(context, ref) || !context.mounted) return;
  }
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  final messenger = ScaffoldMessenger.of(context);
  final day = DateFormat('yyyyMMdd');
  final base = 'MyBudgetly_${day.format(report.range.start)}-${day.format(report.range.lastDay)}';
  try {
    final ExportFile file;
    if (format == ExportFormat.csv) {
      file = ExportFile(
        bytes: CsvExport.encode(CsvExport.build(report.transactions, l10n)),
        fileName: '$base.csv',
        mimeType: 'text/csv',
      );
    } else {
      final fonts = await ref.read(pdfFontsProvider.future);
      final bytes = await PdfExport.build(
        report: report,
        l10n: l10n,
        locale: locale,
        fonts: fonts,
        generatedAt: ref.read(clockProvider)(),
        walletName: walletName,
      );
      file = ExportFile(bytes: bytes, fileName: '$base.pdf', mimeType: 'application/pdf');
    }
    final delivery = ref.read(exportDeliveryProvider);
    // The share sheet and save dialog leave the app; do not lock on return.
    final guard = ref.read(awayGuardProvider);
    var delivered = true;
    if (save) {
      delivered = await guard.run(() => delivery.save(file));
      if (delivered) messenger.showMessage(l10n.exportSaved);
    } else {
      await guard.run(() => delivery.share(file));
    }
    // The earned PDF is used only once a file has actually been handed over.
    if (delivered && paidWithCredit && !ref.read(isPremiumProvider)) {
      await ref.read(usageProvider.notifier).usePdfCredit();
    }
  } catch (_) {
    messenger.showMessage(l10n.exportFailed);
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.report, required this.premium});

  final Report report;
  final bool premium;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  ExportFormat _format = ExportFormat.pdf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.exportTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              l10n.exportSummary(widget.report.range.label(locale), widget.report.transactions.length),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            SegmentedButton<ExportFormat>(
              key: const Key('exportFormat'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ExportFormat.pdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(l10n.exportPdf),
                ),
                ButtonSegment(
                  value: ExportFormat.csv,
                  icon: const Icon(Icons.table_chart_outlined),
                  label: Text(l10n.exportCsv),
                ),
              ],
              selected: {_format},
              onSelectionChanged: (s) => setState(() => _format = s.first),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_format == ExportFormat.pdf && !widget.premium) ...[
                  const PremiumBadge(),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    _format == ExportFormat.pdf ? l10n.exportPdfHint : l10n.exportCsvHint,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('exportSave'),
                    onPressed: () => Navigator.pop(context, (_format, true)),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(l10n.exportSave),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('exportShare'),
                    onPressed: () => Navigator.pop(context, (_format, false)),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: Text(l10n.exportShare),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
