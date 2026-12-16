import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/money/currency.dart';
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
    await batch.commit(noResult: true);
  }
}
