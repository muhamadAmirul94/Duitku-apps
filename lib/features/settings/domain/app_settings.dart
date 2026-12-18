import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/number_style.dart';
import '../../../core/region/country.dart';
import '../../../core/utils/budget_cycle.dart';

/// Supported UI languages.
/// The app's languages. To add one, see docs/TRANSLATING.md.
enum AppLanguage {
  malay('ms', 'Bahasa Melayu'),
  english('en', 'English');

  const AppLanguage(this.code, this.nativeName);
  final String code;

  /// The language's name in itself, shown untranslated in the language picker.
  final String nativeName;

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) =>
      values.firstWhere((l) => l.code == code, orElse: () => AppLanguage.malay);

  /// Picks English for English-speaking devices and Bahasa Melayu otherwise,
  /// since MyBudgetly is built for the Malaysian market.
  static AppLanguage fromDeviceLocale(Locale locale) =>
      locale.languageCode == 'en' ? AppLanguage.english : AppLanguage.malay;
}

@immutable
class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.language,
    required this.onboardingComplete,
    this.billReminders = true,
    this.currencyCode = 'MYR',
    this.hideBalances = false,
    this.blockScreenshots = false,
    this.countryCode,
    this.numberFormat = autoNumberFormat,
    this.budgetStartDay = 1,
    this.islamicOptions = false,
  });

  /// [numberFormat] value that follows the country.
  static const autoNumberFormat = 'auto';

  /// Latest day a budget month may start on, so every month has it.

  final ThemeMode themeMode;
  final AppLanguage language;
  final bool onboardingComplete;

  /// Local notifications before bills are due. On by default; Android still
  /// asks the user for notification permission.
  final bool billReminders;

  /// ISO 4217 code of the app currency (`Currency.fromCode`).
  final String currencyCode;

  /// Shows balances on Home and in Wallets as dots until tapped.
  final bool hideBalances;

  /// FLAG_SECURE: no screenshots, screen recording or recent-apps preview.
  final bool blockScreenshots;

  /// ISO country code, or null for "Global / other". Optional; separate from language and currency.
  final String? countryCode;

  /// [autoNumberFormat] or a [NumberStyle.key].
  final String numberFormat;

  /// Day of the month budgets start on (1 = calendar months), 1-[BudgetCycle.maxStartDay].
  final int budgetStartDay;

  /// Offers Islamic savings options (the Hajj goal type). Off by default; the app never asks about
  /// religion.
  final bool islamicOptions;

  Country? get country => Country.fromCode(countryCode);

  RegionTemplate get template => country?.template ?? RegionTemplate.universal;

  /// The separators amounts are shown with.
  NumberStyle get numberStyle =>
      NumberStyle.fromKey(numberFormat) ?? country?.numberStyle ?? NumberStyle.standard;

  /// The symbol goes after the amount only in automatic mode, for the country's own currency.
  bool get symbolAfter {
    final c = country;
    return numberFormat == autoNumberFormat && c != null && c.symbolAfter && c.currencyCode == currencyCode;
  }

  /// The locale for dates and Material texts: the language plus the country when the date formats
  /// know that pair (en_MY and en_GB write "16 Dec 2026"). English elsewhere uses day-first British
  /// dates, except where month-first is usual (US, Philippines). Malay is the same everywhere.
  Locale get locale {
    final c = country;
    if (c == null || language != AppLanguage.english) return language.locale;
    if (DateFormat.localeExists('en_${c.code}')) return Locale('en', c.code);
    return const {'US', 'PH'}.contains(c.code) ? language.locale : const Locale('en', 'GB');
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    bool? onboardingComplete,
    bool? billReminders,
    String? currencyCode,
    bool? hideBalances,
    bool? blockScreenshots,
    String? Function()? countryCode,
    String? numberFormat,
    int? budgetStartDay,
    bool? islamicOptions,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    language: language ?? this.language,
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    billReminders: billReminders ?? this.billReminders,
    currencyCode: currencyCode ?? this.currencyCode,
    hideBalances: hideBalances ?? this.hideBalances,
    blockScreenshots: blockScreenshots ?? this.blockScreenshots,
    countryCode: countryCode == null ? this.countryCode : countryCode(),
    numberFormat: numberFormat ?? this.numberFormat,
    budgetStartDay: budgetStartDay ?? this.budgetStartDay,
    islamicOptions: islamicOptions ?? this.islamicOptions,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.language == language &&
      other.onboardingComplete == onboardingComplete &&
      other.billReminders == billReminders &&
      other.currencyCode == currencyCode &&
      other.hideBalances == hideBalances &&
      other.blockScreenshots == blockScreenshots &&
      other.countryCode == countryCode &&
      other.numberFormat == numberFormat &&
      other.budgetStartDay == budgetStartDay &&
      other.islamicOptions == islamicOptions;

  @override
  int get hashCode => Object.hash(
    themeMode,
    language,
    onboardingComplete,
    billReminders,
    currencyCode,
    hideBalances,
    blockScreenshots,
    countryCode,
    numberFormat,
    budgetStartDay,
    islamicOptions,
  );
}
