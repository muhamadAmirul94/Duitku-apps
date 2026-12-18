import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_utils.dart';

/// An amount at a moment: a signed wallet movement or a debt repayment.
@immutable
class DatedAmount {
  const DatedAmount(this.at, this.sen);

  final DateTime at;
  final int sen;
}

/// Money in one group of wallets: opening balances plus signed transactions.
@immutable
class WalletTrack {
  const WalletTrack({required this.openingSen, required this.movements});

  static const empty = WalletTrack(openingSen: 0, movements: []);

  final int openingSen;

  /// Income positive, expenses negative. Transfers between wallets of the same group cancel out
  /// and are left out; a transfer between groups is one movement in each.
  final List<DatedAmount> movements;

  /// The balance just before [t].
  int at(DateTime t) => movements.fold(openingSen, (sum, m) => m.at.isBefore(t) ? sum + m.sen : sum);

  /// The balance with every movement, as wallet balances show it.
  int get current => movements.fold(openingSen, (sum, m) => sum + m.sen);
}

/// Values typed in on days (`yyyymmdd`): savings account balances or an asset's values.
@immutable
class ValueSeries {
  const ValueSeries(this.records);

  /// `(recordedOn, valueSen)`, any order.
  final List<(int, int)> records;

  /// The latest value recorded on or before the day of [t]; 0 before the first record.
  int at(DateTime t) {
    final key = AppDates.dateKey(t);
    var bestDay = 0;
    var value = 0;
    for (final (day, sen) in records) {
      if (day <= key && day >= bestDay) {
        bestDay = day;
        value = sen;
      }
    }
    return value;
  }

  /// The latest value recorded, whatever its day.
  int get current {
    var bestDay = 0;
    var value = 0;
    for (final (day, sen) in records) {
      if (day >= bestDay) {
        bestDay = day;
        value = sen;
      }
    }
    return value;
  }
}

/// A debt as history sees it: nothing before it was added, the balance the user set, then that
/// balance less the repayments recorded after it.
@immutable
class DebtTrack {
  const DebtTrack({
    required this.isLent,
    required this.balanceSen,
    required this.balanceAt,
    required this.addedAt,
    required this.repayments,
    required this.outstandingSen,
  });

  final bool isLent;
  final int balanceSen;

  /// When the balance was last set (a repayment after this lowers it).
  final DateTime balanceAt;
  final DateTime addedAt;

  /// Repayments that count against [balanceSen].
  final List<DatedAmount> repayments;

  /// What is outstanding today, as the debt screens show it.
  final int outstandingSen;

  /// Outstanding just before [t]: nothing before the debt was added, the balance the user set
  /// until then, then that balance less the repayments before [t].
  int at(DateTime t) {
    if (!addedAt.isBefore(t)) return 0;
    if (!balanceAt.isBefore(t)) return balanceSen;
    final paid = repayments.fold(0, (sum, r) => r.at.isBefore(t) ? sum + r.sen : sum);
    final left = balanceSen - paid;
    return left < 0 ? 0 : left;
  }
}

/// What the user owns and owes at one moment, in integer sen.
@immutable
class NetWorth {
  const NetWorth({
    required this.walletsSen,
    required this.creditCardsSen,
    required this.savingsSen,
    required this.assetsSen,
    required this.owedToYouSen,
    required this.debtsSen,
    required this.liabilitiesSen,
  });

  /// Cash, bank, e-wallet and other wallets (may be negative when a wallet is overdrawn), plus any
  /// credit-card credit.
  final int walletsSen;

  /// What the credit-card wallets owe.
  final int creditCardsSen;

  /// Long-term savings accounts (ASB, EPF, retirement...).
  final int savingsSen;

  /// Assets the user values by hand.
  final int assetsSen;

  /// Money lent to others, still outstanding.
  final int owedToYouSen;

  /// Debts the user owes (not credit cards, which follow their wallet).
  final int debtsSen;

  /// Liabilities the user values by hand.
  final int liabilitiesSen;

  int get ownSen => walletsSen + savingsSen + assetsSen + owedToYouSen;

  int get oweSen => creditCardsSen + debtsSen + liabilitiesSen;

  int get netSen => ownSen - oweSen;
}

@immutable
class NetWorthPoint {
  const NetWorthPoint(this.date, this.value);

  /// The day the point describes: the last day of a month, or today.
  final DateTime date;
  final NetWorth value;
}

/// Everything net worth is worked out from.
@immutable
class NetWorthInputs {
  const NetWorthInputs({
    required this.wallets,
    required this.cards,
    required this.savings,
    required this.assets,
    required this.liabilities,
    required this.debts,
  });

  final WalletTrack wallets;
  final WalletTrack cards;
  final List<ValueSeries> savings;
  final List<ValueSeries> assets;
  final List<ValueSeries> liabilities;
  final List<DebtTrack> debts;

  /// The earliest moment anything was recorded, or null when nothing was.
  DateTime? get firstRecord {
    DateTime? first;
    void take(DateTime t) {
      if (first == null || t.isBefore(first!)) first = t;
    }

    for (final m in [...wallets.movements, ...cards.movements]) {
      take(m.at);
    }
    for (final s in [...savings, ...assets, ...liabilities]) {
      for (final (day, _) in s.records) {
        take(AppDates.fromDateKey(day));
      }
    }
    for (final d in debts) {
      take(d.addedAt);
    }
    return first;
  }
}

/// Works out net worth now and over time. Pure Dart, integer sen.
abstract final class NetWorthEngine {
  /// Month ends shown in the history, besides today.
  static const int historyMonths = 11;

  /// Net worth just before [end] (an exclusive instant), or with everything recorded so far when
  /// [end] is null.
  static NetWorth at(NetWorthInputs inputs, DateTime? end) {
    final cards = end == null ? inputs.cards.current : inputs.cards.at(end);
    final wallets = end == null ? inputs.wallets.current : inputs.wallets.at(end);
    final day = end?.subtract(const Duration(milliseconds: 1));
    int sum(List<ValueSeries> series) =>
        series.fold(0, (total, s) => total + (day == null ? s.current : s.at(day)));
    var owedToYou = 0;
    var debts = 0;
    for (final d in inputs.debts) {
      final sen = end == null ? d.outstandingSen : d.at(end);
      if (d.isLent) {
        owedToYou += sen;
      } else {
        debts += sen;
      }
    }
    return NetWorth(
      walletsSen: wallets + (cards > 0 ? cards : 0),
      creditCardsSen: cards < 0 ? -cards : 0,
      savingsSen: sum(inputs.savings),
      assetsSen: sum(inputs.assets),
      owedToYouSen: owedToYou,
      debtsSen: debts,
      liabilitiesSen: sum(inputs.liabilities),
    );
  }

  /// Today's net worth: every balance as the rest of the app shows it.
  static NetWorth now(NetWorthInputs inputs) => at(inputs, null);

  /// The last day of each of the previous [historyMonths] months that has records, then today.
  static List<NetWorthPoint> history(NetWorthInputs inputs, DateTime now) {
    final first = inputs.firstRecord;
    final month = AppDates.monthOf(now);
    final points = <NetWorthPoint>[];
    for (var i = historyMonths; i >= 1; i--) {
      final end = AppDates.startOfMonth(AppDates.addMonths(month, -i + 1));
      if (first == null || !first.isBefore(end)) continue;
      points.add(NetWorthPoint(end.subtract(const Duration(days: 1)), at(inputs, end)));
    }
    points.add(NetWorthPoint(AppDates.startOfDay(now), NetWorthEngine.now(inputs)));
    return points;
  }

  /// Net worth at the end of last month, or null when nothing was recorded by then.
  static NetWorth? endOfLastMonth(NetWorthInputs inputs, DateTime now) {
    final end = AppDates.startOfMonth(AppDates.monthOf(now));
    final first = inputs.firstRecord;
    if (first == null || !first.isBefore(end)) return null;
    return at(inputs, end);
  }
}
