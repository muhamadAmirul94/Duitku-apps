import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_provider.dart';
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

class SettingsController extends AsyncNotifier<AppSettings> {
  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  @override
  Future<AppSettings> build() =>
      ref.watch(settingsRepositoryProvider).load(deviceLocale: ref.watch(deviceLocaleProvider));

  Future<void> _update(AppSettings Function(AppSettings) change) async {
    final current = await future;
    final next = change(current);
    await _repo.save(next);
    state = AsyncData(next);
  }

  Future<void> setThemeMode(ThemeMode mode) => _update((s) => s.copyWith(themeMode: mode));

  Future<void> setLanguage(AppLanguage language) => _update((s) => s.copyWith(language: language));

  Future<void> setBillReminders(bool enabled) => _update((s) => s.copyWith(billReminders: enabled));

  Future<void> completeOnboarding() => _update((s) => s.copyWith(onboardingComplete: true));
}
