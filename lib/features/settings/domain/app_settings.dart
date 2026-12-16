import 'package:material_ui/material_ui.dart';

/// Supported UI languages.
enum AppLanguage {
  malay('ms'),
  english('en');

  const AppLanguage(this.code);
  final String code;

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
  });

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

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    bool? onboardingComplete,
    bool? billReminders,
    String? currencyCode,
    bool? hideBalances,
    bool? blockScreenshots,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    language: language ?? this.language,
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    billReminders: billReminders ?? this.billReminders,
    currencyCode: currencyCode ?? this.currencyCode,
    hideBalances: hideBalances ?? this.hideBalances,
    blockScreenshots: blockScreenshots ?? this.blockScreenshots,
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
      other.blockScreenshots == blockScreenshots;

  @override
  int get hashCode => Object.hash(
    themeMode,
    language,
    onboardingComplete,
    billReminders,
    currencyCode,
    hideBalances,
    blockScreenshots,
  );
}
