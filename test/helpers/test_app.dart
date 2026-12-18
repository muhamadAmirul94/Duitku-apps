import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mybudgetly/app/app.dart';
import 'package:mybudgetly/core/database/app_database.dart';
import 'package:mybudgetly/core/database/database_provider.dart';
import 'package:mybudgetly/core/database/migrations.dart';
import 'package:mybudgetly/core/security/secure_store.dart';
import 'package:mybudgetly/features/ads/application/ads_controller.dart';
import 'package:mybudgetly/features/ads/application/ads_platform.dart';
import 'package:mybudgetly/features/backup/application/backup_service.dart';
import 'package:mybudgetly/features/bills/application/reminder_scheduler.dart';
import 'package:mybudgetly/features/bills/application/reminder_sync.dart';
import 'package:mybudgetly/features/dashboard/application/dashboard_providers.dart';
import 'package:mybudgetly/features/premium/application/premium_controller.dart';
import 'package:mybudgetly/features/premium/data/premium_store.dart';
import 'package:mybudgetly/features/premium/domain/premium.dart';
import 'package:mybudgetly/features/receipts/application/receipt_providers.dart';
import 'package:mybudgetly/features/receipts/domain/receipt_parser.dart';
import 'package:mybudgetly/features/reports/application/export_delivery.dart';
import 'package:mybudgetly/features/security/application/app_lock.dart';
import 'package:mybudgetly/features/security/application/biometrics.dart';
import 'package:mybudgetly/features/security/application/window_security.dart';
import 'package:mybudgetly/features/settings/application/settings_controller.dart';
import 'package:mybudgetly/features/settings/presentation/settings_screen.dart';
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
  int replaceCalls = 0;
  bool allow = true;

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders, ReminderChannel channel) async {
    replaceCalls++;
    scheduled = reminders;
  }

  /// Notifications shown at once (celebrations, new focus debt).
  final shown = <ScheduledReminder>[];
  final tapController = StreamController<String>.broadcast();
  String? launchRoute;

  @override
  Future<void> showNow(ScheduledReminder reminder, ReminderChannel channel) async => shown.add(reminder);

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Stream<String> get taps => tapController.stream;

  @override
  Future<String?> takeLaunchRoute() async {
    final route = launchRoute;
    launchRoute = null;
    return route;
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

/// The secure store as a map.
class MemorySecureStore implements SecureStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// A fingerprint sensor that answers [succeed].
class FakeBiometricAuth implements BiometricAuth {
  FakeBiometricAuth({this.available = false, this.succeed = true});

  bool available;
  bool succeed;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason, required String title, required String cancel}) async {
    prompts++;
    return succeed;
  }
}

/// Records the window flags instead of calling Android.
class FakeWindowSecurity implements WindowSecurity {
  bool secure = false;
  bool recentsHidden = false;

  @override
  Future<void> setSecure(bool on) async => secure = on;

  @override
  Future<void> setRecentsHidden(bool hidden) async => recentsHidden = hidden;
}

/// Hands back [bytes] as the chosen backup file, or null (cancelled).
class FakeBackupFilePicker implements BackupFilePicker {
  FakeBackupFilePicker([this.bytes]);

  Uint8List? bytes;

  @override
  Future<Uint8List?> pick() async => bytes;
}

/// Google Play as a fake: [owned] is what the store says; [buyOutcome] is
/// what a purchase ends with (null: the purchase screen could not open).
class FakePremiumStore implements PremiumStore {
  FakePremiumStore({this.owned = true, this.available = true, this.buyOutcome = PurchaseOutcome.purchased});

  bool? owned;
  bool available;
  PurchaseOutcome? buyOutcome;
  int purchases = 0;
  final _events = StreamController<PurchaseOutcome>.broadcast();

  /// Sends a purchase update, as Play does for a pending payment that completes.
  void emit(PurchaseOutcome outcome) {
    if (outcome == PurchaseOutcome.purchased) owned = true;
    _events.add(outcome);
  }

  @override
  Stream<PurchaseOutcome> get events => _events.stream;

  @override
  Future<StoreProduct?> product() async =>
      available ? const StoreProduct(id: kPremiumProductId, price: 'RM 29.90') : null;

  @override
  Future<bool> buy(StoreProduct product) async {
    final outcome = buyOutcome;
    if (outcome == null) return false;
    purchases++;
    scheduleMicrotask(() => emit(outcome));
    return true;
  }

  @override
  Future<bool?> owns() async => available ? owned : null;

  @override
  Future<void> restore() async {}

  @override
  void dispose() => _events.close();
}

/// AdMob as a fake. With no [units] (the default) ads are off, as in a
/// release build without AdMob IDs.
class FakeAdsPlatform implements AdsPlatform {
  FakeAdsPlatform({
    this.adUnits = const AdUnits(),
    this.consent = true,
    this.reward = RewardOutcome.earned,
    this.offline = false,
    this.privacyOptions = false,
    this.consentAfterPrivacyOptions,
  });

  AdUnits adUnits;
  bool consent;
  RewardOutcome reward;

  /// No connection: the consent check and the SDK fail.
  bool offline;

  /// The law requires an "Ad privacy choices" entry for this user.
  bool privacyOptions;

  /// The consent the user picks in the privacy options form (null: unchanged).
  bool? consentAfterPrivacyOptions;
  int prepared = 0;
  int privacyOptionsShown = 0;
  int rewardedShown = 0;
  int bannersLoaded = 0;

  @override
  Future<AdUnits> units() async => adUnits;

  @override
  Future<bool> prepare() async {
    prepared++;
    if (offline) throw const SocketException('offline');
    return consent;
  }

  @override
  Future<bool> privacyOptionsRequired() async => privacyOptions;

  @override
  Future<void> showPrivacyOptions() async {
    privacyOptionsShown++;
    consent = consentAfterPrivacyOptions ?? consent;
  }

  @override
  Future<LoadedBanner?> loadBanner(String unitId, int width) async {
    bannersLoaded++;
    return _FakeBanner();
  }

  @override
  Future<RewardOutcome> showRewarded(String unitId) async {
    rewardedShown++;
    return reward;
  }
}

class _FakeBanner implements LoadedBanner {
  @override
  Widget get widget => const ColoredBox(key: Key('fakeAdBanner'), color: Color(0xFFCCCCCC));

  @override
  double get width => 320;

  @override
  double get height => 50;

  @override
  void dispose() {}
}

/// Few PBKDF2 rounds, so tests stay fast. Real hashes use far more.
const kTestKdfIterations = 1000;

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

/// A second in-memory database, separate from [openTestDatabase]'s (which
/// is shared by every open of the same path).
Future<Database> openSeparateDatabase() async {
  sqfliteFfiInit();
  return databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: Migrations.latestVersion,
      singleInstance: false,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, v) => Migrations.run(db, from: 0, to: v),
    ),
  );
}

/// Sends the app to the background and brings it back, as switching apps
/// does.
Future<void> leaveAndReturn(WidgetTester tester) async {
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await tester.pumpAndSettle();
}

/// Types [pin] on the PIN pad.
Future<void> enterPin(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.byKey(Key('pinKey_$d')));
    await tester.pump();
  }
  await tester.pumpAndSettle();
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
  SecureStore? secureStore,
  BiometricAuth? biometrics,
  WindowSecurity? window,
  BackupFilePicker? backupPicker,
  PremiumStore? premiumStore,
  AdsPlatform? ads,
  double textScale = 1,
}) async {
  await initializeDateFormatting();
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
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
        secureStoreProvider.overrideWithValue(secureStore ?? MemorySecureStore()),
        biometricAuthProvider.overrideWithValue(biometrics ?? FakeBiometricAuth()),
        windowSecurityProvider.overrideWithValue(window ?? FakeWindowSecurity()),
        backupFilePickerProvider.overrideWithValue(backupPicker ?? FakeBackupFilePicker()),
        backupScratchFactoryProvider.overrideWithValue(databaseFactoryFfiNoIsolate),
        // Feature tests run as Premium unless they pass a free store.
        premiumStoreProvider.overrideWithValue(premiumStore ?? FakePremiumStore()),
        adsPlatformProvider.overrideWithValue(ads ?? FakeAdsPlatform()),
        pinIterationsProvider.overrideWithValue(kTestKdfIterations),
        backupIterationsProvider.overrideWithValue(kTestKdfIterations),
        packageInfoProvider.overrideWith(
          (ref) => PackageInfo(
            appName: 'MyBudgetly',
            packageName: 'com.ownscreative.mybudgetly',
            version: '0.1.0',
            buildNumber: '1',
          ),
        ),
      ],
      child: const MyBudgetlyApp(),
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

/// Bumps the data revision (as a write does) and waits for reminders to be planned again.
Future<void> bumpData(WidgetTester tester) async {
  final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
  container.read(dataRevisionProvider.notifier).bump();
  await container.read(reminderSyncProvider.future);
  await tester.pumpAndSettle();
}
