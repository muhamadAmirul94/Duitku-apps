import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

/// AdMob ad unit IDs for this build. Empty when ads are not configured (a
/// release build without android/admob.properties shows no ads).
@immutable
class AdUnits {
  const AdUnits({this.banner = '', this.rewarded = ''});

  final String banner;
  final String rewarded;

  bool get configured => banner.isNotEmpty || rewarded.isNotEmpty;
}

enum RewardOutcome { earned, notEarned, unavailable }

/// A banner that has loaded and can be shown.
abstract class LoadedBanner {
  Widget get widget;
  double get width;
  double get height;
  void dispose();
}

/// Google AdMob behind an interface; tests use a fake.
abstract class AdsPlatform {
  Future<AdUnits> units();

  /// Updates consent (showing Google's consent form where the law requires
  /// it) and starts the SDK. True when ads may be requested.
  Future<bool> prepare();

  /// Whether the user must be offered a way to change their consent.
  Future<bool> privacyOptionsRequired();
  Future<void> showPrivacyOptions();

  Future<LoadedBanner?> loadBanner(String unitId, int width);

  /// Loads and shows a rewarded ad; says whether the reward was earned.
  Future<RewardOutcome> showRewarded(String unitId);
}

class GoogleAdsPlatform implements AdsPlatform {
  const GoogleAdsPlatform();

  static const _channel = MethodChannel('com.ownscreative.mybudgetly/ads');

  @override
  Future<AdUnits> units() async {
    if (!Platform.isAndroid) return const AdUnits();
    final map = await _channel.invokeMapMethod<String, String>('adUnits') ?? const {};
    return AdUnits(banner: map['banner'] ?? '', rewarded: map['rewarded'] ?? '');
  }

  @override
  Future<bool> prepare() async {
    final updated = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      updated.complete,
      (_) => updated.complete(),
    );
    await updated.future;
    final shown = Completer<void>();
    await ConsentForm.loadAndShowConsentFormIfRequired((_) => shown.complete());
    await shown.future;
    if (!await ConsentInformation.instance.canRequestAds()) return false;
    await MobileAds.instance.initialize();
    return true;
  }

  @override
  Future<bool> privacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptions() async {
    final done = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((_) => done.complete());
    await done.future;
  }

  @override
  Future<LoadedBanner?> loadBanner(String unitId, int width) async {
    final loaded = Completer<BannerAd?>();
    final ad = BannerAd(
      size: AdSize.getInlineAdaptiveBannerAdSize(width, 120),
      adUnitId: unitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) => loaded.complete(ad as BannerAd),
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          loaded.complete(null);
        },
      ),
    );
    await ad.load();
    final banner = await loaded.future;
    if (banner == null) return null;
    final size = await banner.getPlatformAdSize();
    if (size == null) {
      await banner.dispose();
      return null;
    }
    return _GoogleBanner(banner, size.width.toDouble(), size.height.toDouble());
  }

  @override
  Future<RewardOutcome> showRewarded(String unitId) async {
    final loaded = Completer<RewardedAd?>();
    await RewardedAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: loaded.complete,
        onAdFailedToLoad: (_) => loaded.complete(null),
      ),
    );
    final ad = await loaded.future.timeout(const Duration(seconds: 20), onTimeout: () => null);
    if (ad == null) return RewardOutcome.unavailable;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
      },
    );
    var earned = false;
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    await closed.future;
    return earned ? RewardOutcome.earned : RewardOutcome.notEarned;
  }
}

class _GoogleBanner implements LoadedBanner {
  _GoogleBanner(this._ad, this.width, this.height);

  final BannerAd _ad;

  @override
  final double width;

  @override
  final double height;

  @override
  late final Widget widget = AdWidget(ad: _ad);

  @override
  void dispose() => _ad.dispose();
}
