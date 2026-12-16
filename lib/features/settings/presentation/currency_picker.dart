import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The translated name of [currency], e.g. "Malaysian Ringgit".
String currencyName(AppLocalizations l10n, Currency currency) => switch (currency.code) {
  'MYR' => l10n.curMYR,
  'SGD' => l10n.curSGD,
  'BND' => l10n.curBND,
  'IDR' => l10n.curIDR,
  'THB' => l10n.curTHB,
  'PHP' => l10n.curPHP,
  'VND' => l10n.curVND,
  'CNY' => l10n.curCNY,
  'HKD' => l10n.curHKD,
  'TWD' => l10n.curTWD,
  'JPY' => l10n.curJPY,
  'KRW' => l10n.curKRW,
  'INR' => l10n.curINR,
  'PKR' => l10n.curPKR,
  'BDT' => l10n.curBDT,
  'SAR' => l10n.curSAR,
  'AED' => l10n.curAED,
  'USD' => l10n.curUSD,
  'EUR' => l10n.curEUR,
  'GBP' => l10n.curGBP,
  'AUD' => l10n.curAUD,
  'NZD' => l10n.curNZD,
  'CAD' => l10n.curCAD,
  'CHF' => l10n.curCHF,
  _ => currency.code,
};

/// "Malaysian Ringgit (RM)".
String currencyLabel(AppLocalizations l10n, Currency currency) =>
    '${currencyName(l10n, currency)} (${currency.symbol})';

/// Lets the user pick one of [Currency.all]. Returns null when dismissed.
Future<Currency?> showCurrencyPicker(BuildContext context, {required Currency current}) {
  return showModalBottomSheet<Currency>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _CurrencySheet(current: current),
  );
}

class _CurrencySheet extends StatefulWidget {
  const _CurrencySheet({required this.current});

  final Currency current;

  @override
  State<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<_CurrencySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    final matches = [
      for (final c in Currency.all)
        if (query.isEmpty ||
            c.code.toLowerCase().contains(query) ||
            currencyName(l10n, c).toLowerCase().contains(query))
          c,
    ];

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(l10n.currencyPickerTitle, style: theme.textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: TextField(
              key: const Key('currencySearchField'),
              decoration: InputDecoration(
                hintText: l10n.currencySearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: matches.length,
              itemBuilder: (context, i) {
                final c = matches[i];
                final selected = c == widget.current;
                return ListTile(
                  key: Key('currency_${c.code}'),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.onPrimaryContainer,
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(c.symbol, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  title: Text(currencyName(l10n, c)),
                  subtitle: Text(c.code),
                  trailing: selected ? Icon(Icons.check_rounded, color: theme.colorScheme.primary) : null,
                  selected: selected,
                  onTap: () => Navigator.of(context).pop(c),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
