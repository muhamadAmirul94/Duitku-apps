import 'dart:io';

import 'package:duitku/app/app.dart';
import 'package:duitku/core/database/app_database.dart';
import 'package:duitku/core/database/database_provider.dart';
import 'package:duitku/features/bills/application/reminder_scheduler.dart';
import 'package:duitku/features/bills/application/reminder_sync.dart';
import 'package:duitku/features/dashboard/application/dashboard_providers.dart';
import 'package:duitku/features/receipts/application/receipt_providers.dart';
import 'package:duitku/features/receipts/domain/receipt_parser.dart';
import 'package:duitku/features/reports/application/export_delivery.dart';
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

/// Records reminders instead of scheduling notifications.
class FakeReminderScheduler implements ReminderScheduler {
  List<ScheduledReminder> scheduled = const [];
  int permissionRequests = 0;
  bool allow = true;

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders, ReminderChannel channel) async {
    scheduled = reminders;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }
}

/// Records exports instead of opening the share sheet or save dialog.
class FakeExportDelivery implements ExportDelivery {
  final shared = <ExportFile>[];
  final saved = <ExportFile>[];

  /// What the save dialog answers: false is the user cancelling.
  bool saveResult = true;

  @override
  Future<void> share(ExportFile file) async => shared.add(file);

  @override
  Future<bool> save(ExportFile file) async {
    if (saveResult) saved.add(file);
    return saveResult;
  }
}

/// A 1x1 PNG, a valid image for receipt tests.
const kTinyPng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

/// Hands back a fresh temporary photo, as the camera would, or null when
/// [cancel] is set.
class FakeReceiptPicker implements ReceiptPicker {
  bool cancel = false;
  final sources = <ReceiptSource>[];

  @override
  Future<String?> pick(ReceiptSource source) async {
    sources.add(source);
    if (cancel) return null;
    final dir = Directory.systemTemp.createTempSync('duitku_pick');
    final file = File('${dir.path}/photo.jpg')..writeAsBytesSync(kTinyPng);
    return file.path;
  }
}

/// Returns [lines] as the text of any image.
class FakeReceiptScanner implements ReceiptScanner {
  FakeReceiptScanner([this.lines = const []]);

  List<OcrLine> lines;
  int reads = 0;

  @override
  Future<List<OcrLine>> read(String imagePath) async {
    reads++;
    if (!File(imagePath).existsSync()) throw StateError('missing image');
    return lines;
  }
}

/// A fresh, empty folder for receipt images, removed after the test.
Directory tempReceiptDir() {
  final dir = Directory.systemTemp.createTempSync('duitku_receipts');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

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
  ReminderScheduler? reminders,
  ExportDelivery? exports,
  Directory? receiptDir,
  ReceiptPicker? picker,
  ReceiptScanner? scanner,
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
        reminderSchedulerProvider.overrideWithValue(reminders ?? FakeReminderScheduler()),
        exportDeliveryProvider.overrideWithValue(exports ?? FakeExportDelivery()),
        receiptDirectoryProvider.overrideWithValue(receiptDir ?? tempReceiptDir()),
        receiptPickerProvider.overrideWithValue(picker ?? FakeReceiptPicker()),
        receiptScannerProvider.overrideWithValue(scanner ?? FakeReceiptScanner()),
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

/// Scrolls the first scrollable on screen until [finder] is visible, then
/// taps it. Lists build lazily, so off-screen rows do not exist until then.
/// A negative [delta] scrolls back up.
Future<void> scrollAndTap(WidgetTester tester, Finder finder, {double delta = 200}) async {
  await tester.scrollUntilVisible(finder, delta, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Scrolls the first scrollable on screen until [finder] is visible.
Future<void> scrollTo(WidgetTester tester, Finder finder, {double delta = 200}) async {
  await tester.scrollUntilVisible(finder, delta, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}
