import 'package:duitku/app/app.dart';
import 'package:duitku/core/database/app_database.dart';
import 'package:duitku/core/database/database_provider.dart';
import 'package:duitku/features/dashboard/application/dashboard_providers.dart';
import 'package:duitku/features/settings/application/settings_controller.dart';
import 'package:duitku/features/settings/presentation/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Id of the built-in Cash wallet in a fresh database (the first row of
/// `wallets`, created by schema v3).
const kCashWalletId = 1;

/// Opens a fresh in-memory database with the real schema and migrations.
Future<Database> openTestDatabase() async {
  sqfliteFfiInit();
  return AppDatabase.openAt(inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
}

/// Pumps the full app against [db] with a fixed English device locale.
Future<void> pumpApp(
  WidgetTester tester,
  Database db, {
  Locale deviceLocale = const Locale('en'),
  DateTime? now,
}) async {
  await initializeDateFormatting();
  // A typical Android phone: 1080 x 2340 px at 3x = 360 x 780 dp.
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        deviceLocaleProvider.overrideWithValue(deviceLocale),
        if (now != null) clockProvider.overrideWithValue(() => now),
        packageInfoProvider.overrideWith(
          (ref) => PackageInfo(
            appName: 'DuitKu',
            packageName: 'com.ownscreative.duitku',
            version: '0.1.0',
            buildNumber: '1',
          ),
        ),
      ],
      child: const DuitKuApp(),
    ),
  );
}

/// Lets the splash screen finish its minimum display time and route away.
Future<void> passSplash(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pumpAndSettle();
}
