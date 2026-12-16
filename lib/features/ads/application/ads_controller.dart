import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/security/away_guard.dart';
import '../../premium/application/premium_controller.dart';
import 'ads_platform.dart';

final adsPlatformProvider = Provider<AdsPlatform>((ref) => const GoogleAdsPlatform());

@immutable
class AdsState {
  const AdsState({this.ready = false, this.units = const AdUnits(), this.privacyOptions = false});

  /// Consent is settled and the SDK has started.
  final bool ready;
  final AdUnits units;

  /// The law requires a "privacy choices" entry (shown in Settings).
  final bool privacyOptions;
}

final adsProvider = NotifierProvider<AdsController, AdsState>(AdsController.new);

/// Banners are shown to free users once ads are ready.
final showBannersProvider = Provider<bool>((ref) {
  final ads = ref.watch(adsProvider);
  return ads.ready && ads.units.banner.isNotEmpty && !ref.watch(isPremiumProvider);
});

/// Starts AdMob for free users: consent first, then the SDK. Premium users
/// never start it.
class AdsController extends Notifier<AdsState> {
  Future<void>? _starting;

  AdsPlatform get _platform => ref.read(adsPlatformProvider);

  @override
  AdsState build() => const AdsState();

  Future<void> start() => _starting ??= _start().whenComplete(() {
    // Try again next time if consent or the SDK could not start (e.g. offline).
    if (!state.ready) _starting = null;
  });

  Future<void> _start() async {
    final premium = ref.read(premiumProvider.notifier);
    await premium.ready;
    if (ref.read(isPremiumProvider)) return;
    try {
      final units = await _platform.units();
      if (!units.configured) return;
      // Google's consent form can open full screen; do not lock behind it.
      final ready = await ref.read(awayGuardProvider).run(_platform.prepare);
      final options = await _platform.privacyOptionsRequired();
      state = AdsState(ready: ready, units: units, privacyOptions: options);
    } catch (_) {
      // No ads this time; the app works the same without them.
    }
  }

  Future<void> showPrivacyOptions() async {
    try {
      await ref.read(awayGuardProvider).run(_platform.showPrivacyOptions);
      final ready = await _platform.prepare();
      state = AdsState(ready: ready, units: state.units, privacyOptions: state.privacyOptions);
    } catch (_) {}
  }

  /// Shows a rewarded ad. The reward is only given when the ad says so.
  Future<RewardOutcome> showRewarded() async {
    if (!state.ready) await start();
    if (!state.ready || state.units.rewarded.isEmpty) return RewardOutcome.unavailable;
    try {
      // The ad opens full screen; do not lock behind it.
      return await ref.read(awayGuardProvider).run(() => _platform.showRewarded(state.units.rewarded));
    } catch (_) {
      return RewardOutcome.unavailable;
    }
  }
}
