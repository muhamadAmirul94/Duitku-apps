import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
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

class SettingsController extends AsyncNotifier<AppSettings> {
  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  @override
  Future<AppSettings> build() async {
    final settings = await ref
        .watch(settingsRepositoryProvider)
        .load(deviceLocale: ref.watch(deviceLocaleProvider));
    Money.currency = Currency.fromCode(settings.currencyCode);
    return settings;
  }

  Future<void> _update(AppSettings Function(AppSettings) change) async {
    final current = await future;
    final next = change(current);
    await _repo.save(next);
    state = AsyncData(next);
  }

  /// Changes the currency every amount is shown in. Amounts are relabelled,
  /// never converted. Bumps [dataRevisionProvider] so every screen redraws.
  Future<void> setCurrency(Currency currency) async {
    await _update((s) => s.copyWith(currencyCode: currency.code));
    Money.currency = currency;
    ref.read(dataRevisionProvider.notifier).bump();
  }

  Future<void> setThemeMode(ThemeMode mode) => _update((s) => s.copyWith(themeMode: mode));

  Future<void> setLanguage(AppLanguage language) => _update((s) => s.copyWith(language: language));

  Future<void> setHideBalances(bool hide) => _update((s) => s.copyWith(hideBalances: hide));

  Future<void> setBlockScreenshots(bool block) => _update((s) => s.copyWith(blockScreenshots: block));

  Future<void> setBillReminders(bool enabled) => _update((s) => s.copyWith(billReminders: enabled));

  Future<void> completeOnboarding() => _update((s) => s.copyWith(onboardingComplete: true));
}
