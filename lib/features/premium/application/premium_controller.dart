import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/security/away_guard.dart';
import '../../../core/security/secure_store.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../data/premium_store.dart';
import '../data/usage_store.dart';
import '../domain/premium.dart';

final premiumStoreProvider = Provider<PremiumStore>((ref) {
  final store = PlayPremiumStore();
  ref.onDispose(store.dispose);
  return store;
});

@immutable
class PremiumState {
  const PremiumState({
    this.loaded = false,
    this.owned = false,
    this.product,
    this.productChecked = false,
    this.busy = false,
    this.pending = false,
  });

  /// False until the cached answer has been read; ads wait for it.
  final bool loaded;
  final bool owned;

  /// The product as the store sells it; null if the store could not be
  /// reached or the product is not set up yet.
  final StoreProduct? product;
  final bool productChecked;

  /// A purchase or restore is in progress.
  final bool busy;

  /// The store accepted a payment that has not completed yet (for example a
  /// cash payment at a convenience store).
  final bool pending;

  PremiumState copyWith({
    bool? loaded,
    bool? owned,
    StoreProduct? Function()? product,
    bool? productChecked,
    bool? busy,
    bool? pending,
  }) => PremiumState(
    loaded: loaded ?? this.loaded,
    owned: owned ?? this.owned,
    product: product == null ? this.product : product(),
    productChecked: productChecked ?? this.productChecked,
    busy: busy ?? this.busy,
    pending: pending ?? this.pending,
  );
}

enum BuyResult { purchased, pending, cancelled, unavailable, failed }

final premiumProvider = NotifierProvider<PremiumController, PremiumState>(PremiumController.new);

/// True when the user owns Premium. Free until proven otherwise.
final isPremiumProvider = Provider<bool>((ref) => ref.watch(premiumProvider.select((s) => s.owned)));

/// Lifetime Premium. The answer is cached in secure storage so the app works
/// offline, and refreshed from the store whenever it can be asked. There is
/// no server: see docs/SECURITY.md for what that means.
class PremiumController extends Notifier<PremiumState> {
  static const cacheKey = 'premium_v1';

  final _ready = Completer<void>();
  Completer<BuyResult>? _buying;

  /// Completes once the cached answer has been read.
  Future<void> get ready => _ready.future;

  SecureStore get _secure => ref.read(secureStoreProvider);
  PremiumStore get _store => ref.read(premiumStoreProvider);

  @override
  PremiumState build() {
    final sub = ref.read(premiumStoreProvider).events.listen(_onEvent);
    ref.onDispose(sub.cancel);
    _load();
    return const PremiumState();
  }

  Future<void> _load() async {
    var cached = false;
    try {
      cached = await _secure.read(cacheKey) == '1';
    } catch (_) {}
    state = state.copyWith(loaded: true, owned: cached || state.owned);
    if (!_ready.isCompleted) _ready.complete();
    await refresh();
  }

  /// Asks the store again. Removes Premium only when the store answers that
  /// it is not owned (for example after a refund), never when offline.
  Future<void> refresh() async {
    bool? owns;
    try {
      owns = await _store.owns();
    } catch (_) {
      owns = null;
    }
    if (owns == true) {
      await _grant();
    } else if (owns == false && state.owned) {
      state = state.copyWith(owned: false);
      try {
        await _secure.delete(cacheKey);
      } catch (_) {}
    }
  }

  Future<void> _grant() async {
    state = state.copyWith(owned: true, pending: false);
    try {
      await _secure.write(cacheKey, '1');
    } catch (_) {}
  }

  Future<void> _onEvent(PurchaseOutcome outcome) async {
    switch (outcome) {
      case PurchaseOutcome.purchased:
        await _grant();
        _finish(BuyResult.purchased);
      case PurchaseOutcome.pending:
        state = state.copyWith(pending: true);
        _finish(BuyResult.pending);
      case PurchaseOutcome.cancelled:
        _finish(BuyResult.cancelled);
      case PurchaseOutcome.failed:
        _finish(BuyResult.failed);
    }
  }

  void _finish(BuyResult result) {
    final buying = _buying;
    _buying = null;
    if (buying != null && !buying.isCompleted) buying.complete(result);
    state = state.copyWith(busy: false);
  }

  /// Loads the price from the store (once, or again after a failure).
  Future<void> loadProduct() async {
    if (state.product != null) return;
    StoreProduct? product;
    try {
      product = await _store.product();
    } catch (_) {
      product = null;
    }
    state = state.copyWith(product: () => product, productChecked: true);
  }

  /// Opens the store's purchase screen and waits for the answer.
  Future<BuyResult> buy() async {
    if (state.owned) return BuyResult.purchased;
    if (state.busy) return BuyResult.failed;
    await loadProduct();
    final product = state.product;
    if (product == null) return BuyResult.unavailable;
    final buying = _buying = Completer<BuyResult>();
    state = state.copyWith(busy: true);
    try {
      // The Play purchase sheet is a system screen; do not lock behind it. The
      // wait is capped so a store that never answers cannot keep the lock off.
      final started = await ref.read(awayGuardProvider).run(() async {
        if (!await _store.buy(product)) return false;
        await buying.future.timeout(const Duration(minutes: 10), onTimeout: () => BuyResult.failed);
        return true;
      });
      if (!started) _finish(BuyResult.failed);
    } catch (_) {
      _finish(BuyResult.failed);
    }
    return buying.future.timeout(
      const Duration(minutes: 10),
      onTimeout: () {
        _finish(BuyResult.failed);
        return BuyResult.failed;
      },
    );
  }

  /// "Restore purchase": asks the store whether Premium is owned. True if it
  /// is (now or already).
  Future<bool?> restore() async {
    state = state.copyWith(busy: true);
    try {
      bool? owns;
      try {
        owns = await _store.owns();
        if (owns != true) await _store.restore();
      } catch (_) {
        owns = null;
      }
      if (owns == true) await _grant();
      return state.owned ? true : owns;
    } finally {
      state = state.copyWith(busy: false);
    }
  }
}

final usageStoreProvider = Provider<UsageStore>((ref) => UsageStore(ref.watch(secureStoreProvider)));

final usageProvider = AsyncNotifierProvider<UsageController, Usage>(UsageController.new);

/// Free receipt scans and PDF exports earned with rewarded ads.
class UsageController extends AsyncNotifier<Usage> {
  int get _month => scanMonthOf(ref.read(clockProvider)());

  @override
  Future<Usage> build() => ref.read(usageStoreProvider).load(_month);

  Future<Usage> _current() async {
    final usage = await future;
    return usage.copyWith(scans: usage.scans.inMonth(_month));
  }

  Future<void> _save(Usage usage) async {
    state = AsyncData(usage);
    try {
      await ref.read(usageStoreProvider).save(usage);
    } catch (_) {}
  }

  /// Free scans left this month.
  Future<int> scansLeft() async => (await _current()).scans.left;

  Future<void> recordScan() async {
    final usage = await _current();
    await _save(usage.copyWith(scans: usage.scans.copyWith(used: usage.scans.used + 1)));
  }

  Future<void> addScans(int count) async {
    final usage = await _current();
    await _save(usage.copyWith(scans: usage.scans.copyWith(bonus: usage.scans.bonus + count)));
  }

  Future<void> addPdfCredit() async {
    final usage = await _current();
    await _save(usage.copyWith(pdfCredits: usage.pdfCredits + 1));
  }

  /// Uses one PDF credit. False if there was none.
  Future<bool> usePdfCredit() async {
    final usage = await _current();
    if (usage.pdfCredits <= 0) return false;
    await _save(usage.copyWith(pdfCredits: usage.pdfCredits - 1));
    return true;
  }
}
