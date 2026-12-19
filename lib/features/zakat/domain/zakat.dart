import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/date_utils.dart';

/// The user's zakat choices, stored as JSON under `zakat_v1` in `settings`.
///
/// Everything is the user's own input: the nisab (or the gold price it is worked out from), the
/// zakat date (haul) and which kinds of wealth count. Rules differ between schools and states, so
/// MyBudgetly never decides for the user and never fetches prices.
@immutable
class ZakatSettings {
  const ZakatSettings({
    this.nisabSen,
    this.goldPricePerGramSen,
    this.haulDate,
    this.remind = true,
    this.includeWallets = true,
    this.includeSavingsAccounts = false,
    this.includeGold = true,
    this.includeInvestments = false,
    this.includeOwedToYou = false,
    this.businessSen = 0,
    this.otherSen = 0,
    this.deductSen = 0,
  });

  /// Nisab typed in by the user. Wins over [goldPricePerGramSen] when both are set.
  final int? nisabSen;

  /// Gold price per gram, typed in by the user; the nisab is then [ZakatEngine.nisabGoldGrams] of it.
  final int? goldPricePerGramSen;

  /// The next zakat date (end of the haul) as yyyymmdd, or null when not set.
  final int? haulDate;
  final bool remind;

  final bool includeWallets;
  final bool includeSavingsAccounts;
  final bool includeGold;
  final bool includeInvestments;
  final bool includeOwedToYou;

  /// Typed in: business wealth (cash, stock, money owed to the business).
  final int businessSen;

  /// Typed in: any other wealth the user counts.
  final int otherSen;

  /// Typed in: debts due now that the user deducts.
  final int deductSen;

  DateTime? get haul => haulDate == null ? null : AppDates.fromDateKey(haulDate!);

  ZakatSettings copyWith({
    int? Function()? nisabSen,
    int? Function()? goldPricePerGramSen,
    int? Function()? haulDate,
    bool? remind,
    bool? includeWallets,
    bool? includeSavingsAccounts,
    bool? includeGold,
    bool? includeInvestments,
    bool? includeOwedToYou,
    int? businessSen,
    int? otherSen,
    int? deductSen,
  }) => ZakatSettings(
    nisabSen: nisabSen == null ? this.nisabSen : nisabSen(),
    goldPricePerGramSen: goldPricePerGramSen == null ? this.goldPricePerGramSen : goldPricePerGramSen(),
    haulDate: haulDate == null ? this.haulDate : haulDate(),
    remind: remind ?? this.remind,
    includeWallets: includeWallets ?? this.includeWallets,
    includeSavingsAccounts: includeSavingsAccounts ?? this.includeSavingsAccounts,
    includeGold: includeGold ?? this.includeGold,
    includeInvestments: includeInvestments ?? this.includeInvestments,
    includeOwedToYou: includeOwedToYou ?? this.includeOwedToYou,
    businessSen: businessSen ?? this.businessSen,
    otherSen: otherSen ?? this.otherSen,
    deductSen: deductSen ?? this.deductSen,
  );

  String toJson() => jsonEncode({
    'nisab': nisabSen,
    'goldPrice': goldPricePerGramSen,
    'haul': haulDate,
    'remind': remind,
    'wallets': includeWallets,
    'savingsAccounts': includeSavingsAccounts,
    'gold': includeGold,
    'investments': includeInvestments,
    'owedToYou': includeOwedToYou,
    'business': businessSen,
    'other': otherSen,
    'deduct': deductSen,
  });

  /// Reads [raw] leniently: anything missing or out of range falls back to the default.
  static ZakatSettings fromJson(String? raw) {
    const d = ZakatSettings();
    if (raw == null) return d;
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return d;
    }
    if (decoded is! Map) return d;
    int? amount(String k, {bool positive = false}) {
      final v = decoded is Map ? decoded[k] : null;
      if (v is! int || v < 0 || v > Money.maxSen || (positive && v == 0)) return null;
      return v;
    }

    bool flag(String k, bool fallback) {
      final v = decoded is Map ? decoded[k] : null;
      return v is bool ? v : fallback;
    }

    final haul = decoded['haul'];
    return ZakatSettings(
      nisabSen: amount('nisab', positive: true),
      goldPricePerGramSen: amount('goldPrice', positive: true),
      haulDate: haul is int && haul >= 19000101 && haul <= 29991231 ? haul : null,
      remind: flag('remind', d.remind),
      includeWallets: flag('wallets', d.includeWallets),
      includeSavingsAccounts: flag('savingsAccounts', d.includeSavingsAccounts),
      includeGold: flag('gold', d.includeGold),
      includeInvestments: flag('investments', d.includeInvestments),
      includeOwedToYou: flag('owedToYou', d.includeOwedToYou),
      businessSen: amount('business') ?? 0,
      otherSen: amount('other') ?? 0,
      deductSen: amount('deduct') ?? 0,
    );
  }

  @override
  bool operator ==(Object other) => other is ZakatSettings && other.toJson() == toJson();

  @override
  int get hashCode => toJson().hashCode;
}

/// What the app already knows, each figure as of today.
@immutable
class ZakatSources {
  const ZakatSources({
    this.walletsSen = 0,
    this.savingsAccountsSen = 0,
    this.goldSen = 0,
    this.investmentsSen = 0,
    this.owedToYouSen = 0,
  });

  /// Money in non-credit-card wallets (only positive balances).
  final int walletsSen;

  /// Latest balances of long-term savings accounts (EPF, ASB, Tabung Haji and others).
  final int savingsAccountsSen;

  /// Current values of gold assets.
  final int goldSen;

  /// Current values of investment assets.
  final int investmentsSen;

  /// Money others owe the user (lent debts still outstanding).
  final int owedToYouSen;
}

enum ZakatLineKind { wallets, savingsAccounts, gold, investments, owedToYou, business, other }

@immutable
class ZakatLine {
  const ZakatLine(this.kind, this.amountSen, {required this.included});

  final ZakatLineKind kind;
  final int amountSen;
  final bool included;
}

@immutable
class ZakatResult {
  const ZakatResult({
    required this.lines,
    required this.deductSen,
    required this.wealthSen,
    required this.nisabSen,
    required this.dueSen,
  });

  final List<ZakatLine> lines;
  final int deductSen;

  /// Included wealth less deductions, never below zero.
  final int wealthSen;

  /// Null until the user sets a nisab or a gold price.
  final int? nisabSen;

  /// 2.5% of [wealthSen], rounded up to the sen, when it reaches the nisab; otherwise 0.
  final int dueSen;

  bool get hasNisab => nisabSen != null;
  bool get meetsNisab => nisabSen != null && wealthSen >= nisabSen!;
}

/// Zakat arithmetic. Pure Dart, integer sen only.
abstract final class ZakatEngine {
  /// Grams of gold commonly used for the nisab (Malaysian state authorities use 85 g).
  static const nisabGoldGrams = 85;

  /// A lunar (Hijri) year is about 354 days; used only to suggest the next zakat date.
  static const lunarYearDays = 354;

  /// The nisab from the user's settings, or null.
  static int? nisab(ZakatSettings s) {
    if (s.nisabSen != null) return s.nisabSen;
    final price = s.goldPricePerGramSen;
    if (price == null) return null;
    return (price * nisabGoldGrams).clamp(0, Money.maxSen);
  }

  /// 2.5% of [wealthSen], rounded up to the next sen.
  static int rate(int wealthSen) => wealthSen <= 0 ? 0 : (wealthSen * 25 + 999) ~/ 1000;

  static ZakatResult calculate(ZakatSources src, ZakatSettings s) {
    final lines = [
      ZakatLine(ZakatLineKind.wallets, src.walletsSen, included: s.includeWallets),
      ZakatLine(ZakatLineKind.savingsAccounts, src.savingsAccountsSen, included: s.includeSavingsAccounts),
      ZakatLine(ZakatLineKind.gold, src.goldSen, included: s.includeGold),
      ZakatLine(ZakatLineKind.investments, src.investmentsSen, included: s.includeInvestments),
      ZakatLine(ZakatLineKind.owedToYou, src.owedToYouSen, included: s.includeOwedToYou),
      ZakatLine(ZakatLineKind.business, s.businessSen, included: true),
      ZakatLine(ZakatLineKind.other, s.otherSen, included: true),
    ];
    var total = 0;
    for (final l in lines) {
      if (l.included && l.amountSen > 0) total += l.amountSen;
    }
    final wealth = total > s.deductSen ? total - s.deductSen : 0;
    final nisab = ZakatEngine.nisab(s);
    final due = nisab != null && wealth >= nisab ? rate(wealth) : 0;
    return ZakatResult(lines: lines, deductSen: s.deductSen, wealthSen: wealth, nisabSen: nisab, dueSen: due);
  }

  /// The zakat date one lunar year after [haul], as a suggestion the user can change.
  static DateTime nextHaul(DateTime haul) => DateTime(haul.year, haul.month, haul.day + lunarYearDays);
}

/// When to remind about the zakat date: 7 days before and on the day, at [hour]:00.
abstract final class ZakatReminderPlanner {
  static const int hour = 9;
  static const int weekBeforeId = 99000101;
  static const int onTheDayId = 99000102;

  /// Reminders still ahead of [now], as (id, time, days before).
  static List<(int, DateTime, int)> plan(DateTime haul, DateTime now) => [
    for (final (id, days) in const [(weekBeforeId, 7), (onTheDayId, 0)])
      if (DateTime(haul.year, haul.month, haul.day - days, hour).isAfter(now))
        (id, DateTime(haul.year, haul.month, haul.day - days, hour), days),
  ];
}
