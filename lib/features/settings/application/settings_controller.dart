import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/region/country.dart';
import '../../../core/utils/budget_cycle.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

/// Device locale, overridable in tests.
final deviceLocaleProvider = Provider<Locale>((ref) => PlatformDispatcher.instance.locale);

final settingsControllerProvider = AsyncNotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// "Hide balances" is on: balances show as [Money.hidden].
final hideBalancesProvider = Provider<bool>(
  (ref) => ref.watch(settingsControllerProvider.select((s) => s.value?.hideBalances ?? false)),
);

/// The budget month chosen in settings (calendar months until settings load).
final budgetCycleProvider = Provider<BudgetCycle>(
  (ref) => BudgetCycle(ref.watch(settingsControllerProvider.select((s) => s.value?.budgetStartDay ?? 1))),
);

class SettingsController extends AsyncNotifier<AppSettings> {
  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  @override
  Future<AppSettings> build() async {
    final settings = await ref
        .watch(settingsRepositoryProvider)
        .load(deviceLocale: ref.watch(deviceLocaleProvider));
    _applyFormat(settings);
    return settings;
  }

  /// Sets the app-wide currency and number format that [Money] uses.
  static void _applyFormat(AppSettings s) {
    Money.currency = Currency.fromCode(s.currencyCode);
    Money.style = s.numberStyle;
    Money.symbolAfter = s.symbolAfter;
    Region.country = s.country;
  }

  /// Saves a change to how amounts look, then redraws every screen.
  Future<void> _updateFormat(AppSettings Function(AppSettings) change) async {
    await _update(change);
    _applyFormat(state.requireValue);
    ref.read(dataRevisionProvider.notifier).bump();
  }

  /// The user's country, or null for "Global / other". Never changes the language, the currency or
  /// any amount; only which regional options are offered and how numbers and dates look.
  Future<void> setCountry(String? code) => _updateFormat((s) => s.copyWith(countryCode: () => code));

  /// [AppSettings.autoNumberFormat] or a [NumberStyle.key].
  Future<void> setNumberFormat(String format) => _updateFormat((s) => s.copyWith(numberFormat: format));

  Future<void> setBudgetStartDay(int day) async {
    if (day < 1 || day > BudgetCycle.maxStartDay) throw ArgumentError.value(day, 'day');
    await _update((s) => s.copyWith(budgetStartDay: day));
    ref.read(dataRevisionProvider.notifier).bump();
  }

  Future<void> setIslamicOptions(bool on) => _update((s) => s.copyWith(islamicOptions: on));

  Future<void> _update(AppSettings Function(AppSettings) change) async {
    final current = await future;
    final next = change(current);
    await _repo.save(next);
    state = AsyncData(next);
  }

  /// Changes the currency every amount is shown in. Amounts are relabelled,
  /// never converted. Bumps [dataRevisionProvider] so every screen redraws.
  Future<void> setCurrency(Currency currency) =>
      _updateFormat((s) => s.copyWith(currencyCode: currency.code));

  Future<void> setThemeMode(ThemeMode mode) => _update((s) => s.copyWith(themeMode: mode));

  Future<void> setLanguage(AppLanguage language) => _update((s) => s.copyWith(language: language));

  Future<void> setHideBalances(bool hide) => _update((s) => s.copyWith(hideBalances: hide));

  Future<void> setBlockScreenshots(bool block) => _update((s) => s.copyWith(blockScreenshots: block));

  Future<void> setBillReminders(bool enabled) => _update((s) => s.copyWith(billReminders: enabled));

  Future<void> completeOnboarding() => _update((s) => s.copyWith(onboardingComplete: true));
}
