import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/app/routes.dart';
import 'package:mybudgetly/features/ads/application/ads_platform.dart';
import 'package:mybudgetly/features/premium/application/premium_controller.dart';
import 'package:mybudgetly/features/premium/domain/premium.dart';
import 'package:mybudgetly/features/receipts/domain/receipt_parser.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/seed.dart';
import '../helpers/test_app.dart';

void main() {
  late Database db;
  late MemorySecureStore secure;
  late FakePremiumStore store;
  late FakeAdsPlatform ads;
  const units = AdUnits(banner: 'banner', rewarded: 'rewarded');

  setUp(() async {
    db = await openTestDatabase();
    secure = MemorySecureStore();
    store = FakePremiumStore(owned: false);
    ads = FakeAdsPlatform(adUnits: units);
  });
  tearDown(() => db.close());

  Future<void> start(
    WidgetTester tester, {
    DateTime? now,
    FakeExportDelivery? exports,
    FakeReceiptScanner? scanner,
    Directory? receiptDir,
  }) async {
    await pumpApp(
      tester,
      db,
      now: now,
      secureStore: secure,
      premiumStore: store,
      ads: ads,
      exports: exports,
      scanner: scanner,
      receiptDir: receiptDir,
    );
    await passSplash(tester);
  }

  void go(WidgetTester tester, String location) {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).push(location);
  }

  testWidgets('free users see a labelled banner; buying Premium removes it for good', (tester) async {
    await seedFinances(db);
    await start(tester, now: DateTime(2026, 12, 16, 9));
    await scrollTo(tester, find.byKey(const Key('fakeAdBanner')));
    expect(find.text('Ad'), findsOneWidget);
    expect(ads.prepared, 1);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('No ads, unlimited scans, PDF reports'), findsOneWidget);
    await tester.tap(find.byKey(const Key('premiumTile')));
    await tester.pumpAndSettle();
    expect(find.text('Pay once, use forever'), findsOneWidget);
    expect(find.text('Get Premium · RM 29.90'), findsOneWidget);

    await tester.tap(find.byKey(const Key('buyPremium')));
    await tester.pumpAndSettle();
    expect(store.purchases, 1);
    expect(find.text('Premium unlocked. Thank you!'), findsOneWidget);
    expect(find.text('You have Premium'), findsOneWidget);
    expect(find.byKey(const Key('buyPremium')), findsNothing);
    expect(secure.values[PremiumController.cacheKey], '1');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Lifetime · thank you!'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fakeAdBanner'), skipOffstage: false), findsNothing);
  });

  testWidgets('offline free user: the app works with no ads and no errors', (tester) async {
    ads.offline = true;
    await seedFinances(db);
    await start(tester, now: DateTime(2026, 12, 16, 9));
    expect(find.byKey(const Key('fakeAdBanner'), skipOffstage: false), findsNothing);
    expect(find.text('Ad', skipOffstage: false), findsNothing);
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fakeAdBanner'), skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ad privacy choices appear in Settings only when required, and not for Premium', (
    tester,
  ) async {
    ads.privacyOptions = true;
    await seedFinances(db);
    await start(tester, now: DateTime(2026, 12, 16, 9));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final tile = find.text('Ad privacy choices');
    await scrollTo(tester, tile);
    expect(tile, findsOneWidget);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(ads.privacyOptionsShown, 1);

    store.owned = true;
    go(tester, Routes.premium);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('restorePremium')));
    await tester.pumpAndSettle();
    expect(find.text('Premium restored'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Delete all data'), findsOneWidget); // The same part of the list as before.
    expect(find.byKey(const Key('adPrivacyTile')), findsNothing);
  });

  testWidgets('restore purchase on a new phone', (tester) async {
    await seedFinances(db);
    store.owned = null; // Play has not answered at start.
    await start(tester, now: DateTime(2026, 12, 16, 9));
    go(tester, Routes.premium);
    await tester.pumpAndSettle();
    store.owned = true;
    await tester.tap(find.byKey(const Key('restorePremium')));
    await tester.pumpAndSettle();
    expect(find.text('Premium restored'), findsOneWidget);
    expect(find.text('You have Premium'), findsOneWidget);
  });

  testWidgets('the payoff planner is locked for free users and opens with Premium', (tester) async {
    await seedFinances(db);
    await start(tester, now: DateTime(2026, 12, 16, 9));
    go(tester, Routes.payoffPlanner);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plannerLocked')), findsOneWidget);
    await tester.tap(find.byKey(const Key('plannerGetPremium')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('buyPremium')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plannerLocked')), findsNothing);
  });

  testWidgets('PDF needs Premium or an ad; CSV stays free', (tester) async {
    await seedFinances(db);
    final exports = FakeExportDelivery();
    await start(tester, now: DateTime(2026, 12, 16, 9), exports: exports);
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();

    // CSV: no questions asked.
    await tester.tap(find.byKey(const Key('exportButton')));
    await tester.pumpAndSettle();
    expect(find.text('Premium'), findsOneWidget);
    await tester.tap(find.text('CSV'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportShare')));
    await tester.pumpAndSettle();
    expect(exports.shared, hasLength(1));

    // PDF: the ad is closed early, so nothing is exported.
    ads.reward = RewardOutcome.notEarned;
    await tester.tap(find.byKey(const Key('exportButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportSave')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pdfLockedSheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('offerWatchAd')));
    await tester.pumpAndSettle();
    expect(find.text('The ad was closed early, so nothing was unlocked.'), findsOneWidget);
    expect(exports.saved, isEmpty);

    // Watching to the end exports this one PDF and uses the credit.
    ads.reward = RewardOutcome.earned;
    await tester.pump(const Duration(seconds: 5)); // let the message go
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportSave')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('offerWatchAd')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(exports.saved.single.fileName, endsWith('.pdf'));
    expect(secure.values['usage_pdf_credits'], '0');
    expect(ads.rewardedShown, 2);
  });

  testWidgets('five free scans a month; an ad adds three; the photo is kept either way', (tester) async {
    await seedFinances(db);
    final today = DateTime.now();
    secure.values.addAll({'usage_scan_month': '${scanMonthOf(today)}', 'usage_scan_used': '4'});
    final scanner = FakeReceiptScanner([
      OcrLine('Date: ${DateFormat('dd/MM/yyyy').format(today)}'),
      const OcrLine('TOTAL RM 12.40'),
    ]);
    await start(tester, scanner: scanner, receiptDir: tempReceiptDir());
    go(tester, Routes.newTransaction);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('scansLeft')));
    expect(find.text('1 of 5 free scans left this month'), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('scanReceiptButton')), delta: -200);

    // The last free scan.
    await tester.tap(find.byKey(const Key('scanReceiptButton')));
    await tester.pumpAndSettle();
    expect(scanner.reads, 1);
    await tester.tap(find.byKey(const Key('useSuggestion')));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('scansLeft')));
    expect(find.text('0 of 5 free scans left this month'), findsOneWidget);

    // None left: "Not now" keeps the photo without scanning it.
    await scrollAndTap(tester, find.byKey(const Key('receiptCamera')));
    expect(find.byKey(const Key('scanLimitSheet')), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(scanner.reads, 1);
    expect(find.text('Photo attached without scanning'), findsOneWidget);

    // Watching an ad adds three scans and scans this photo.
    await scrollAndTap(tester, find.byKey(const Key('receiptCamera')));
    await tester.tap(find.byKey(const Key('offerWatchAd')));
    await tester.pumpAndSettle();
    expect(scanner.reads, 2);
    expect(secure.values['usage_scan_bonus'], '3');
    expect(secure.values['usage_scan_used'], '6');
  });
}
