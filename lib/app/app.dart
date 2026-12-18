import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/bills/application/reminder_sync.dart';
import '../features/premium/application/premium_controller.dart';
import '../features/security/application/app_lock.dart';
import '../features/security/application/window_security.dart';
import '../features/security/presentation/lock_screen.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/domain/app_settings.dart';
import '../l10n/generated/app_localizations.dart';
import 'router.dart';

class MyBudgetlyApp extends ConsumerStatefulWidget {
  const MyBudgetlyApp({super.key});

  @override
  ConsumerState<MyBudgetlyApp> createState() => _MyBudgetlyAppState();
}

class _MyBudgetlyAppState extends ConsumerState<MyBudgetlyApp> {
  // Re-plan bill reminders when the app comes back, since the date may have
  // changed while it was in the background.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(reminderSyncProvider);
        // Picks up purchases completed outside the app (e.g. a pending payment) and refunds.
        ref.read(premiumProvider.notifier).refresh();
      },
      // The app lock counts the time spent away from MyBudgetly.
      onHide: () => ref.read(appLockProvider.notifier).appHidden(),
      onShow: () => ref.read(appLockProvider.notifier).appShown(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps reminders scheduled; the result is not shown.
    ref.listen(reminderSyncProvider, (_, _) {});
    // Keeps FLAG_SECURE and the recent-apps preview in step with the settings.
    ref.listen(windowSecuritySyncProvider, (_, _) {});
    final settings = ref.watch(settingsControllerProvider).value;
    final deviceLocale = ref.watch(deviceLocaleProvider);
    final language = settings?.language ?? AppLanguage.fromDeviceLocale(deviceLocale);
    final locale = settings?.locale ?? language.locale;

    return MaterialApp.router(
      title: 'MyBudgetly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings?.themeMode ?? ThemeMode.system,
      locale: locale,
      // The country variant (e.g. en_GB) is listed so dates and Material texts use it; strings come
      // from the language's ARB file.
      supportedLocales: [...AppLocalizations.supportedLocales, if (locale.countryCode != null) locale],
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AppLockGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
