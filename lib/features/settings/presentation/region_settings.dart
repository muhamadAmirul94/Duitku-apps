import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/number_style.dart';
import '../../../core/region/country.dart';
import '../../../core/utils/budget_cycle.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/settings_controller.dart';
import '../domain/app_settings.dart';
import 'currency_picker.dart';

/// The translated name of [country], or "Global / other" for null.
String countryName(AppLocalizations l10n, Country? country) => switch (country?.code) {
  null => l10n.countryGlobal,
  'MY' => l10n.countryMY,
  'SG' => l10n.countrySG,
  'BN' => l10n.countryBN,
  'ID' => l10n.countryID,
  'TH' => l10n.countryTH,
  'PH' => l10n.countryPH,
  'VN' => l10n.countryVN,
  'CN' => l10n.countryCN,
  'HK' => l10n.countryHK,
  'TW' => l10n.countryTW,
  'JP' => l10n.countryJP,
  'KR' => l10n.countryKR,
  'IN' => l10n.countryIN,
  'PK' => l10n.countryPK,
  'BD' => l10n.countryBD,
  'SA' => l10n.countrySA,
  'AE' => l10n.countryAE,
  'US' => l10n.countryUS,
  'GB' => l10n.countryGB,
  'IE' => l10n.countryIE,
  'DE' => l10n.countryDE,
  'FR' => l10n.countryFR,
  'NL' => l10n.countryNL,
  'ES' => l10n.countryES,
  'IT' => l10n.countryIT,
  'AU' => l10n.countryAU,
  'NZ' => l10n.countryNZ,
  'CA' => l10n.countryCA,
  'CH' => l10n.countryCH,
  final String code => code,
};

/// What the user picked in [showCountryPicker]: a country, or null for Global.
typedef CountryChoice = ({Country? country});

/// Lets the user pick a country or "Global / other" (listed first). Returns null when dismissed.
Future<CountryChoice?> showCountryPicker(BuildContext context, {required Country? current}) {
  return showModalBottomSheet<CountryChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _CountrySheet(current: current),
  );
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.current});

  final Country? current;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    bool matches(Country? c) =>
        query.isEmpty ||
        countryName(l10n, c).toLowerCase().contains(query) ||
        (c?.code.toLowerCase() == query);
    final items = <Country?>[null, ...Country.all].where(matches).toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(l10n.countryPickerTitle, style: theme.textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: TextField(
              key: const Key('countrySearchField'),
              decoration: InputDecoration(
                hintText: l10n.countrySearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final c = items[i];
                final selected = c == widget.current;
                return ListTile(
                  key: Key('country_${c?.code ?? 'global'}'),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.onPrimaryContainer,
                    child: c == null
                        ? const Icon(Icons.public_rounded)
                        : Text(c.code, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                  title: Text(countryName(l10n, c)),
                  subtitle: Text(c == null ? l10n.countryGlobalHelp : c.currencyCode),
                  trailing: selected ? Icon(Icons.check_rounded, color: theme.colorScheme.primary) : null,
                  selected: selected,
                  onTap: () => Navigator.of(context).pop((country: c)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Region & format" settings: country, currency, number format, budget month and Islamic options.
class RegionSettingsCard extends ConsumerWidget {
  const RegionSettingsCard({super.key, required this.settings, required this.onChangeCurrency});

  final AppSettings? settings;

  /// Opens the currency picker (with its confirmation), owned by the settings screen.
  final VoidCallback onChangeCurrency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final s = settings;
    final style = s?.numberStyle ?? NumberStyle.standard;
    final auto = s == null || s.numberFormat == AppSettings.autoNumberFormat;
    final startDay = s?.budgetStartDay ?? 1;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            key: const Key('countryTile'),
            leading: const Icon(Icons.public_rounded),
            title: Text(l10n.countrySetting),
            subtitle: Text(countryName(l10n, s?.country)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: s == null ? null : () => _changeCountry(context, ref, s),
          ),
          const Divider(),
          ListTile(
            key: const Key('currencyTile'),
            leading: const Icon(Icons.payments_outlined),
            title: Text(l10n.currency),
            subtitle: Text(currencyLabel(l10n, Currency.fromCode(s?.currencyCode))),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: s == null ? null : onChangeCurrency,
          ),
          const Divider(),
          ListTile(
            key: const Key('numberFormatTile'),
            leading: const Icon(Icons.pin_outlined),
            title: Text(l10n.numberFormat),
            subtitle: Text(auto ? l10n.numberFormatAutoHelp(style.example) : style.example),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: s == null ? null : () => _changeNumberFormat(context, ref, s),
          ),
          const Divider(),
          ListTile(
            key: const Key('budgetStartDayTile'),
            leading: const Icon(Icons.event_available_outlined),
            title: Text(l10n.budgetStartDay),
            subtitle: Text(startDay == 1 ? l10n.budgetStartDayFirst : l10n.budgetStartDayValue(startDay)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: s == null ? null : () => _changeStartDay(context, ref, startDay),
          ),
          const Divider(),
          SwitchListTile(
            key: const Key('islamicOptionsSwitch'),
            secondary: const Icon(Icons.mosque_outlined),
            title: Text(l10n.islamicOptions),
            subtitle: Text(l10n.islamicOptionsHelp),
            value: s?.islamicOptions ?? false,
            onChanged: s == null
                ? null
                : (v) =>
                      _run(context, () => ref.read(settingsControllerProvider.notifier).setIslamicOptions(v)),
          ),
          if (s?.islamicOptions ?? false) ...[
            const Divider(),
            ListTile(
              key: const Key('zakatTile'),
              leading: const Icon(Icons.volunteer_activism_outlined),
              title: Text(l10n.zakatOpen),
              subtitle: Text(l10n.zakatOpenHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.zakat),
            ),
          ],
        ],
      ),
    );
  }

  static Future<void> _run(BuildContext context, Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).saveFailed;
    try {
      await action();
    } catch (_) {
      messenger.showMessage(failed);
    }
  }

  Future<void> _changeCountry(BuildContext context, WidgetRef ref, AppSettings s) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showCountryPicker(context, current: s.country);
    if (picked == null || picked.country == s.country || !context.mounted) return;
    final country = picked.country;
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(settingsControllerProvider.notifier);
    try {
      await controller.setCountry(country?.code);
      messenger.showMessage(l10n.countryChanged(countryName(l10n, country)));
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
      return;
    }
    // Offer the country's currency, never switch it silently.
    if (country == null || country.currencyCode == s.currencyCode || !context.mounted) return;
    final currency = Currency.fromCode(country.currencyCode);
    final current = Currency.fromCode(s.currencyCode);
    final use = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.currency_exchange_rounded),
        title: Text(l10n.countrySuggestCurrencyTitle(currency.code)),
        content: Text(l10n.countrySuggestCurrencyBody(current.code, currency.code)),
        actions: [
          TextButton(
            key: const Key('keepCurrency'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepCurrency(current.code)),
          ),
          TextButton(
            key: const Key('useCountryCurrency'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.useCurrency(currency.code)),
          ),
        ],
      ),
    );
    if (use != true) return;
    try {
      await controller.setCurrency(currency);
      messenger.showMessage(l10n.currencyChanged(currency.code));
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _changeNumberFormat(BuildContext context, WidgetRef ref, AppSettings s) async {
    final l10n = AppLocalizations.of(context);
    final countryStyle = s.country?.numberStyle ?? NumberStyle.standard;
    final options = [AppSettings.autoNumberFormat, for (final style in NumberStyle.values) style.key];
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.numberFormat),
        children: [
          RadioGroup<String>(
            groupValue: s.numberFormat,
            onChanged: (v) => Navigator.pop(context, v),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final key in options)
                  RadioListTile<String>(
                    key: Key('numberFormat_$key'),
                    value: key,
                    title: Text(
                      key == AppSettings.autoNumberFormat
                          ? l10n.numberFormatAuto
                          : NumberStyle.fromKey(key)!.example,
                      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                    subtitle: key == AppSettings.autoNumberFormat
                        ? Text(countryStyle.example)
                        : key == NumberStyle.indian.key
                        ? Text(l10n.numberFormatIndian)
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked == null || picked == s.numberFormat || !context.mounted) return;
    await _run(context, () => ref.read(settingsControllerProvider.notifier).setNumberFormat(picked));
  }

  Future<void> _changeStartDay(BuildContext context, WidgetRef ref, int current) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.budgetStartDay),
        contentPadding: const EdgeInsets.only(top: 12),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(l10n.budgetStartDayHelp, style: Theme.of(context).textTheme.bodySmall),
              ),
              Flexible(
                child: RadioGroup<int>(
                  groupValue: current,
                  onChanged: (v) => Navigator.pop(context, v),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (var day = 1; day <= BudgetCycle.maxStartDay; day++)
                        RadioListTile<int>(
                          key: Key('startDay_$day'),
                          value: day,
                          title: Text(day == 1 ? l10n.budgetStartDayFirst : l10n.budgetStartDayValue(day)),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel))],
      ),
    );
    if (picked == null || picked == current || !context.mounted) return;
    await _run(context, () => ref.read(settingsControllerProvider.notifier).setBudgetStartDay(picked));
  }
}
