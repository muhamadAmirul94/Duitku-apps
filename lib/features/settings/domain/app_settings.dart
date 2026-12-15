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
  /// since DuitKu is built for the Malaysian market.
  static AppLanguage fromDeviceLocale(Locale locale) =>
      locale.languageCode == 'en' ? AppLanguage.english : AppLanguage.malay;
}

@immutable
class AppSettings {
  const AppSettings({required this.themeMode, required this.language, required this.onboardingComplete});

  final ThemeMode themeMode;
  final AppLanguage language;
  final bool onboardingComplete;

  AppSettings copyWith({ThemeMode? themeMode, AppLanguage? language, bool? onboardingComplete}) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        language: language ?? this.language,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.language == language &&
      other.onboardingComplete == onboardingComplete;

  @override
  int get hashCode => Object.hash(themeMode, language, onboardingComplete);
}
