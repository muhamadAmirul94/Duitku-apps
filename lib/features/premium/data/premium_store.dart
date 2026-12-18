import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../domain/premium.dart';

/// The Premium product as the store sells it, with the price in the user's
/// own currency (set per country in Play Console).
@immutable
class StoreProduct {
  const StoreProduct({required this.id, required this.price});

  final String id;
  final String price;
}

enum PurchaseOutcome { purchased, pending, cancelled, failed }

/// The app store, behind an interface so tests (and a future App Store
/// version) can provide their own. There is no server: the store's own
/// records decide whether Premium is owned.
abstract class PremiumStore {
  /// Purchase updates for the Premium product, including purchases that
  /// complete later (for example a pending cash payment).
  Stream<PurchaseOutcome> get events;

  /// Null when the store cannot be reached or the product is not set up.
  Future<StoreProduct?> product();

  /// Opens the store's purchase screen. False if it could not be opened.
  Future<bool> buy(StoreProduct product);

  /// Whether the store says Premium is owned; null when it could not be asked.
  Future<bool?> owns();

  /// Asks the store to send past purchases again (used by the App Store).
  Future<void> restore();

  void dispose();
}

/// Google Play Billing through `in_app_purchase`.
class PlayPremiumStore implements PremiumStore {
  PlayPremiumStore() {
    _subscription = _iap.purchaseStream.listen(_onUpdates, onError: (_) {});
  }

  final _iap = InAppPurchase.instance;
  final _events = StreamController<PurchaseOutcome>.broadcast();
  late final StreamSubscription<List<PurchaseDetails>> _subscription;
  ProductDetails? _details;

  @override
  Stream<PurchaseOutcome> get events => _events.stream;

  Future<void> _onUpdates(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.productID != kPremiumProductId) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          _events.add(PurchaseOutcome.pending);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          // Acknowledges the purchase; Play refunds unacknowledged purchases after 3 days.
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
          _events.add(PurchaseOutcome.purchased);
        case PurchaseStatus.canceled:
          _events.add(PurchaseOutcome.cancelled);
        case PurchaseStatus.error:
          _events.add(PurchaseOutcome.failed);
      }
    }
  }

  @override
  Future<StoreProduct?> product() async {
    if (!await _iap.isAvailable()) return null;
    final response = await _iap.queryProductDetails({kPremiumProductId});
    if (response.productDetails.isEmpty) return null;
    final details = _details = response.productDetails.first;
    return StoreProduct(id: details.id, price: details.price);
  }

  @override
  Future<bool> buy(StoreProduct product) async {
    final details = _details;
    if (details == null || details.id != product.id) return false;
    return _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: details));
  }

  @override
  Future<bool?> owns() async {
    if (!Platform.isAndroid || !await _iap.isAvailable()) return null;
    final android = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    final response = await android.queryPastPurchases();
    if (response.error != null) return null;
    var owned = false;
    for (final p in response.pastPurchases) {
      if (p.productID != kPremiumProductId || p.status != PurchaseStatus.purchased) continue;
      owned = true;
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
    return owned;
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  void dispose() {
    _subscription.cancel();
    _events.close();
  }
}
