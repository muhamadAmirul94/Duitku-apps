import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// The one Premium product: a lifetime, non-consumable purchase. The same ID
/// must be created in Google Play Console (and later App Store Connect).
const kPremiumProductId = 'mybudgetly_premium_lifetime';

/// Receipt scans a free user gets each calendar month.
const kFreeScansPerMonth = 5;

/// Extra scans (this month) for watching one rewarded ad.
const kScansPerRewardedAd = 3;

/// What needs Premium. Everything else is free.
enum PremiumFeature { receiptScan, pdfExport, payoffPlanner }

/// `year * 100 + month`, the month a scan count belongs to.
int scanMonthOf(DateTime date) => date.year * 100 + date.month;

/// A free user's receipt scans for one month. Pure.
@immutable
class ScanAllowance {
  const ScanAllowance({required this.month, this.used = 0, this.bonus = 0});

  final int month;
  final int used;

  /// Scans added this month by rewarded ads.
  final int bonus;

  int get limit => kFreeScansPerMonth + bonus;
  int get left => math.max(0, limit - used);

  /// This allowance in [month]: a new month starts again from zero.
  ScanAllowance inMonth(int month) => month == this.month ? this : ScanAllowance(month: month);

  ScanAllowance copyWith({int? used, int? bonus}) =>
      ScanAllowance(month: month, used: used ?? this.used, bonus: bonus ?? this.bonus);

  @override
  bool operator ==(Object other) =>
      other is ScanAllowance && other.month == month && other.used == used && other.bonus == bonus;

  @override
  int get hashCode => Object.hash(month, used, bonus);
}

/// Free-tier usage: receipt scans and PDF exports earned by watching ads.
@immutable
class Usage {
  const Usage({required this.scans, this.pdfCredits = 0});

  final ScanAllowance scans;
  final int pdfCredits;

  Usage copyWith({ScanAllowance? scans, int? pdfCredits}) =>
      Usage(scans: scans ?? this.scans, pdfCredits: pdfCredits ?? this.pdfCredits);
}
