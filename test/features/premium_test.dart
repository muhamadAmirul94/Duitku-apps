import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudgetly/core/security/secure_store.dart';
import 'package:mybudgetly/features/ads/application/ads_controller.dart';
import 'package:mybudgetly/features/ads/application/ads_platform.dart';
import 'package:mybudgetly/features/dashboard/application/dashboard_providers.dart';
import 'package:mybudgetly/features/premium/application/premium_controller.dart';
import 'package:mybudgetly/features/premium/data/premium_store.dart';
import 'package:mybudgetly/features/premium/data/usage_store.dart';
import 'package:mybudgetly/features/premium/domain/premium.dart';

import '../helpers/test_app.dart';

void main() {
  group('ScanAllowance', () {
    test('five free scans a month, plus scans earned with ads', () {
      const a = ScanAllowance(month: 202612);
      expect(a.left, kFreeScansPerMonth);
      expect(a.copyWith(used: 5).left, 0);
      expect(a.copyWith(used: 7).left, 0);
      expect(a.copyWith(used: 5, bonus: kScansPerRewardedAd).left, 3);
      expect(a.copyWith(used: 6, bonus: 3).limit, 8);
    });

    test('a new month starts from zero, bonus scans included', () {
      const a = ScanAllowance(month: 202612, used: 5, bonus: 3);
      expect(a.inMonth(202612), a);
      expect(a.inMonth(202701), const ScanAllowance(month: 202701));
      expect(scanMonthOf(DateTime(2027, 1, 31, 23, 59)), 202701);
    });
  });

  group('UsageStore', () {
    test('saves and loads; another month resets scans but keeps PDF credits', () async {
      final secure = MemorySecureStore();
      final store = UsageStore(secure);
      expect((await store.load(202612)).scans, const ScanAllowance(month: 202612));
      await store.save(const Usage(scans: ScanAllowance(month: 202612, used: 4, bonus: 3), pdfCredits: 2));
      final same = await store.load(202612);
      expect(same.scans, const ScanAllowance(month: 202612, used: 4, bonus: 3));
      expect(same.pdfCredits, 2);
      final next = await store.load(202701);
      expect(next.scans, const ScanAllowance(month: 202701));
      expect(next.pdfCredits, 2);
    });

    test('ignores damaged values', () async {
      final secure = MemorySecureStore()
        ..values.addAll({'usage_scan_month': '202612', 'usage_scan_used': 'x', 'usage_pdf_credits': '-4'});
      final usage = await UsageStore(secure).load(202612);
      expect(usage.scans.used, 0);
      expect(usage.pdfCredits, 0);
    });
  });

  group('PremiumController', () {
    late MemorySecureStore secure;
    late FakePremiumStore store;

    ProviderContainer make() {
      final c = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(secure),
          premiumStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    Future<PremiumController> ready(ProviderContainer c) async {
      final controller = c.read(premiumProvider.notifier);
      await controller.ready;
      await Future<void>.delayed(Duration.zero);
      return controller;
    }

    setUp(() {
      secure = MemorySecureStore();
      store = FakePremiumStore(owned: false);
    });

    test('free when the store says so', () async {
      final c = make();
      await ready(c);
      expect(c.read(isPremiumProvider), isFalse);
      expect(secure.values, isEmpty);
    });

    test('a purchase unlocks Premium and is remembered offline', () async {
      final c = make();
      final controller = await ready(c);
      expect(await controller.buy(), BuyResult.purchased);
      expect(c.read(isPremiumProvider), isTrue);
      expect(secure.values[PremiumController.cacheKey], '1');

      // Next start with no connection: the cached answer is used.
      store.available = false;
      final offline = make();
      await ready(offline);
      expect(offline.read(isPremiumProvider), isTrue);
    });

    test('a refund removes Premium once the store says it is not owned', () async {
      secure.values[PremiumController.cacheKey] = '1';
      store.owned = false;
      final c = make();
      await ready(c);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(isPremiumProvider), isFalse);
      expect(secure.values.containsKey(PremiumController.cacheKey), isFalse);
    });

    test('a pending payment unlocks when Play confirms it', () async {
      store.buyOutcome = PurchaseOutcome.pending;
      final c = make();
      final controller = await ready(c);
      expect(await controller.buy(), BuyResult.pending);
      expect(c.read(premiumProvider).pending, isTrue);
      expect(c.read(isPremiumProvider), isFalse);
      store.emit(PurchaseOutcome.purchased);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(isPremiumProvider), isTrue);
      expect(c.read(premiumProvider).pending, isFalse);
    });

    test('cancelled, failed and unavailable purchases change nothing', () async {
      final c = make();
      final controller = await ready(c);
      store.buyOutcome = PurchaseOutcome.cancelled;
      expect(await controller.buy(), BuyResult.cancelled);
      store.buyOutcome = PurchaseOutcome.failed;
      expect(await controller.buy(), BuyResult.failed);
      store.buyOutcome = null;
      expect(await controller.buy(), BuyResult.failed);
      expect(c.read(premiumProvider).busy, isFalse);
      store.available = false;
      final offline = make();
      expect(await (await ready(offline)).buy(), BuyResult.unavailable);
      expect(c.read(isPremiumProvider), isFalse);
      expect(secure.values, isEmpty);
    });

    test('restore finds a purchase made on another phone', () async {
      final c = make();
      final controller = await ready(c);
      expect(await controller.restore(), isFalse);
      store.owned = true;
      expect(await controller.restore(), isTrue);
      expect(c.read(isPremiumProvider), isTrue);
      store.available = false;
      final offline = make();
      secure.values.clear();
      expect(await (await ready(offline)).restore(), isNull);
    });
  });

  group('UsageController', () {
    test('counts scans per month and PDF credits', () async {
      var now = DateTime(2026, 12, 31, 22);
      final secure = MemorySecureStore();
      final c = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(secure),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(c.dispose);
      final usage = c.read(usageProvider.notifier);
      await c.read(usageProvider.future);
      for (var i = 0; i < 5; i++) {
        await usage.recordScan();
      }
      expect(await usage.scansLeft(), 0);
      await usage.addScans(kScansPerRewardedAd);
      expect(await usage.scansLeft(), 3);
      expect(secure.values['usage_scan_used'], '5');

      expect(await usage.usePdfCredit(), isFalse);
      await usage.addPdfCredit();
      expect(await usage.usePdfCredit(), isTrue);
      expect(await usage.usePdfCredit(), isFalse);

      now = DateTime(2027, 1, 1, 0, 5);
      expect(await usage.scansLeft(), kFreeScansPerMonth);
      await usage.recordScan();
      expect(secure.values['usage_scan_month'], '202701');
      expect(secure.values['usage_scan_used'], '1');
      expect(secure.values['usage_scan_bonus'], '0');
    });
  });

  group('AdsController', () {
    ProviderContainer make(FakePremiumStore store, FakeAdsPlatform ads) {
      final c = ProviderContainer(
        overrides: [
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          premiumStoreProvider.overrideWithValue(store),
          adsPlatformProvider.overrideWithValue(ads),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    const units = AdUnits(banner: 'b', rewarded: 'r');

    test('Premium users never start AdMob', () async {
      final ads = FakeAdsPlatform(adUnits: units);
      final c = make(FakePremiumStore(owned: true), ads);
      await c.read(premiumProvider.notifier).ready;
      await Future<void>.delayed(Duration.zero);
      await c.read(adsProvider.notifier).start();
      expect(ads.prepared, 0);
      expect(c.read(showBannersProvider), isFalse);
    });

    test('no ads without ad unit IDs (a release build without AdMob set up)', () async {
      final ads = FakeAdsPlatform();
      final c = make(FakePremiumStore(owned: false), ads);
      await c.read(adsProvider.notifier).start();
      expect(ads.prepared, 0);
      expect(await c.read(adsProvider.notifier).showRewarded(), RewardOutcome.unavailable);
    });

    test('free users get banners after consent; buying Premium removes them', () async {
      final store = FakePremiumStore(owned: false);
      final ads = FakeAdsPlatform(adUnits: units);
      final c = make(store, ads);
      await c.read(adsProvider.notifier).start();
      expect(ads.prepared, 1);
      expect(c.read(showBannersProvider), isTrue);
      expect(await c.read(adsProvider.notifier).showRewarded(), RewardOutcome.earned);
      await c.read(premiumProvider.notifier).buy();
      expect(c.read(showBannersProvider), isFalse);
    });

    test('no consent, no ads; asked again next time', () async {
      final ads = FakeAdsPlatform(adUnits: units, consent: false);
      final c = make(FakePremiumStore(owned: false), ads);
      await c.read(adsProvider.notifier).start();
      expect(c.read(showBannersProvider), isFalse);
      expect(await c.read(adsProvider.notifier).showRewarded(), RewardOutcome.unavailable);
      expect(ads.prepared, 2);
      expect(ads.rewardedShown, 0);
    });

    test('offline: no ads and no error; ads start once the connection is back', () async {
      final ads = FakeAdsPlatform(adUnits: units, offline: true);
      final c = make(FakePremiumStore(owned: false), ads);
      await c.read(adsProvider.notifier).start();
      expect(c.read(adsProvider).ready, isFalse);
      expect(c.read(showBannersProvider), isFalse);
      expect(await c.read(adsProvider.notifier).showRewarded(), RewardOutcome.unavailable);
      expect(ads.rewardedShown, 0);

      ads.offline = false;
      await c.read(adsProvider.notifier).start();
      expect(c.read(showBannersProvider), isTrue);
    });

    test('a rewarded ad closed early gives no reward', () async {
      final ads = FakeAdsPlatform(adUnits: units, reward: RewardOutcome.notEarned);
      final c = make(FakePremiumStore(owned: false), ads);
      await c.read(adsProvider.notifier).start();
      expect(await c.read(adsProvider.notifier).showRewarded(), RewardOutcome.notEarned);
    });

    test('Ad privacy choices: offered when required; withdrawing consent stops ads', () async {
      final ads = FakeAdsPlatform(adUnits: units, privacyOptions: true, consentAfterPrivacyOptions: false);
      final c = make(FakePremiumStore(owned: false), ads);
      await c.read(adsProvider.notifier).start();
      expect(c.read(adsProvider).privacyOptions, isTrue);
      expect(c.read(showBannersProvider), isTrue);

      await c.read(adsProvider.notifier).showPrivacyOptions();
      expect(ads.privacyOptionsShown, 1);
      expect(c.read(showBannersProvider), isFalse);
      expect(await c.read(adsProvider.notifier).showRewarded(), RewardOutcome.unavailable);
    });
  });
}
