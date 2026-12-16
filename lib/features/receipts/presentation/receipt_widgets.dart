import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/receipt_providers.dart';
import '../domain/receipt.dart';
import '../domain/receipt_parser.dart';

/// A receipt image (decrypted in memory), or a placeholder while it loads or if the file is
/// gone.
class ReceiptImage extends ConsumerWidget {
  const ReceiptImage({super.key, required this.fileName, this.fit = BoxFit.cover, this.cacheWidth});

  final String fileName;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    Widget broken(BuildContext context) => ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(child: Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant)),
    );
    return switch (ref.watch(receiptBytesProvider(fileName))) {
      AsyncData(:final value) => Image.memory(
        value,
        fit: fit,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (context, _, _) => broken(context),
      ),
      AsyncError() => broken(context),
      _ => ColoredBox(color: scheme.surfaceContainerHighest),
    };
  }
}

/// One thumbnail in the transaction form.
class ReceiptThumb {
  const ReceiptThumb({required this.key, required this.fileName});

  final String key;
  final String fileName;
}

/// The receipts block of the transaction form: thumbnails, plus buttons to
/// take or choose a photo.
class ReceiptSection extends StatelessWidget {
  const ReceiptSection({
    super.key,
    required this.thumbs,
    required this.canAdd,
    required this.busy,
    required this.onCamera,
    required this.onGallery,
    required this.onOpen,
    required this.onRemove,
  });

  final List<ReceiptThumb> thumbs;
  final bool canAdd;
  final bool busy;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final ValueChanged<ReceiptThumb> onOpen;
  final ValueChanged<ReceiptThumb> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.receiptsLabel, style: theme.textTheme.titleSmall)),
            if (busy)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 8),
                  Text(l10n.receiptReading, style: theme.textTheme.bodySmall),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (thumbs.isNotEmpty) ...[
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: thumbs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final t = thumbs[i];
                return Stack(
                  children: [
                    Semantics(
                      button: true,
                      label: l10n.receiptOpen,
                      child: InkWell(
                        key: Key('receiptThumb_$i'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => onOpen(t),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 80,
                            height: 104,
                            child: ReceiptImage(fileName: t.fileName, cacheWidth: 240),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: InkWell(
                          key: Key('removeReceipt_$i'),
                          customBorder: const CircleBorder(),
                          onTap: () => onRemove(t),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Colors.white,
                              semanticLabel: l10n.receiptRemove,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (canAdd)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('receiptCamera'),
                  onPressed: busy ? null : onCamera,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(l10n.receiptTakePhoto, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('receiptGallery'),
                  onPressed: busy ? null : onGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.receiptChoosePhoto, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          )
        else
          Text(
            l10n.receiptLimit(kMaxReceiptsPerTransaction),
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
        const SizedBox(height: 6),
        Text(
          l10n.receiptPrivacyNote,
          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
        ),
      ],
    );
  }
}

/// What the user chose to use from a scanned receipt.
@immutable
class AppliedSuggestion {
  const AppliedSuggestion({this.amountSen, this.date, this.merchant});

  final int? amountSen;
  final DateTime? date;
  final String? merchant;
}

/// Shows what was read from a receipt and lets the user choose what to use.
Future<AppliedSuggestion?> showReceiptSuggestionSheet(
  BuildContext context,
  ReceiptSuggestion suggestion, {
  required bool noteIsEmpty,
}) {
  return showModalBottomSheet<AppliedSuggestion>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _SuggestionSheet(suggestion: suggestion, noteIsEmpty: noteIsEmpty),
  );
}

class _SuggestionSheet extends StatefulWidget {
  const _SuggestionSheet({required this.suggestion, required this.noteIsEmpty});

  final ReceiptSuggestion suggestion;
  final bool noteIsEmpty;

  @override
  State<_SuggestionSheet> createState() => _SuggestionSheetState();
}

class _SuggestionSheetState extends State<_SuggestionSheet> {
  late bool _amount = widget.suggestion.amountSen != null;
  late bool _date = widget.suggestion.date != null;
  // Do not replace a note the user typed unless they ask.
  late bool _merchant = widget.suggestion.merchant != null && widget.noteIsEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final s = widget.suggestion;
    Widget option(Key key, bool value, ValueChanged<bool> onChanged, String title, String text) =>
        CheckboxListTile(
          key: key,
          value: value,
          onChanged: (v) => setState(() => onChanged(v ?? false)),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(title, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
          subtitle: Text(text, style: theme.textTheme.titleMedium),
        );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.receiptFoundTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              l10n.receiptFoundBody,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            if (s.amountSen != null)
              option(
                const Key('useAmount'),
                _amount,
                (v) => _amount = v,
                l10n.amountLabel,
                Money.format(s.amountSen!),
              ),
            if (s.date != null)
              option(
                const Key('useDate'),
                _date,
                (v) => _date = v,
                l10n.dateLabel,
                DateFormat.yMMMEd(locale).format(s.date!),
              ),
            if (s.merchant != null)
              option(
                const Key('useMerchant'),
                _merchant,
                (v) => _merchant = v,
                l10n.receiptMerchantAsNote,
                s.merchant!,
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.receiptSkip),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('useSuggestion'),
                    onPressed: !_amount && !_date && !_merchant
                        ? null
                        : () => Navigator.pop(
                            context,
                            AppliedSuggestion(
                              amountSen: _amount ? s.amountSen : null,
                              date: _date ? s.date : null,
                              merchant: _merchant ? s.merchant : null,
                            ),
                          ),
                    child: Text(l10n.receiptUse),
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

/// A receipt full screen, with pinch to zoom.
class ReceiptViewerScreen extends StatelessWidget {
  const ReceiptViewerScreen({super.key, required this.fileName});

  final String fileName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        // The app theme gives titles an explicit colour, which would be dark on black here.
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(color: Colors.white),
        title: Text(l10n.receiptViewerTitle),
      ),
      body: InteractiveViewer(
        maxScale: 6,
        child: Center(
          child: ReceiptImage(fileName: fileName, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
