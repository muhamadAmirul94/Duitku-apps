import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/number_style.dart';
import '../../../core/region/country.dart';
import '../../../core/utils/budget_cycle.dart';
import '../domain/app_settings.dart';

/// Persists app preferences in the `settings` key/value table.
class SettingsRepository {
  SettingsRepository(this._db);

  final Database _db;

  static const _kThemeMode = 'theme_mode';
  static const _kLanguage = 'language';
  static const _kOnboardingComplete = 'onboarding_complete';
  static const _kBillReminders = 'bill_reminders';
  static const _kCurrency = 'currency';
  static const _kHideBalances = 'hide_balances';
  static const _kBlockScreenshots = 'block_screenshots';
  static const _kCountry = 'country';
  static const _kNumberFormat = 'number_format';
  static const _kBudgetStartDay = 'budget_start_day';
  static const _kIslamicOptions = 'islamic_options';

  Future<AppSettings> load({required Locale deviceLocale}) async {
    final rows = await _db.query('settings');
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == map[_kThemeMode],
        orElse: () => ThemeMode.system,
      ),
      language: map.containsKey(_kLanguage)
          ? AppLanguage.fromCode(map[_kLanguage])
          : AppLanguage.fromDeviceLocale(deviceLocale),
      onboardingComplete: map[_kOnboardingComplete] == 'true',
      billReminders: map[_kBillReminders] != 'false',
      currencyCode: Currency.fromCode(map[_kCurrency]).code,
      hideBalances: map[_kHideBalances] == 'true',
      blockScreenshots: map[_kBlockScreenshots] == 'true',
      countryCode: Country.fromCode(map[_kCountry])?.code,
      numberFormat: NumberStyle.fromKey(map[_kNumberFormat])?.key ?? AppSettings.autoNumberFormat,
      budgetStartDay: switch (int.tryParse(map[_kBudgetStartDay] ?? '')) {
        final d? when d >= 1 && d <= BudgetCycle.maxStartDay => d,
        _ => 1,
      },
      islamicOptions: map[_kIslamicOptions] == 'true',
    );
  }

  Future<void> save(AppSettings settings) async {
    final batch = _db.batch();
    void put(String key, String value) =>
        batch.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
    put(_kThemeMode, settings.themeMode.name);
    put(_kLanguage, settings.language.code);
    put(_kOnboardingComplete, settings.onboardingComplete.toString());
    put(_kBillReminders, settings.billReminders.toString());
    put(_kCurrency, settings.currencyCode);
    put(_kHideBalances, settings.hideBalances.toString());
    put(_kBlockScreenshots, settings.blockScreenshots.toString());
    // "Global / other" is stored as an empty value, so an upgrade never infers a country again.
    put(_kCountry, settings.countryCode ?? '');
    put(_kNumberFormat, settings.numberFormat);
    put(_kBudgetStartDay, settings.budgetStartDay.toString());
    put(_kIslamicOptions, settings.islamicOptions.toString());
    await batch.commit(noResult: true);
  }
}
