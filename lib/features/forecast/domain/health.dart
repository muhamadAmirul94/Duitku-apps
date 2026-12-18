import 'package:material_ui/material_ui.dart';

/// Money in and out in one complete budget month (transfers never count).
@immutable
class MonthFlow {
  const MonthFlow({required this.incomeSen, required this.expenseSen});

  final int incomeSen;

  /// Every expense, debt repayments and bill payments included.
  final int expenseSen;
}

/// The four parts of the health score.
enum HealthPart { savingsRate, debtLoad, emergencyFund, budgets }

/// One part of the score: a measured value and 0–[HealthScore.partMax] points, or not available.
@immutable
class HealthComponent {
  const HealthComponent({required this.part, required this.points, required this.value});

  const HealthComponent.unavailable(this.part) : points = null, value = null;

  final HealthPart part;

  /// 0–[HealthScore.partMax]; null when there is not enough to measure.
  final int? points;

  /// What was measured, by part: savings rate and debt load in basis points (1% = 100), emergency
  /// fund in hundredths of a month, budgets as the percentage of budgets kept.
  final int? value;

  bool get isAvailable => points != null;
}

enum HealthBand { strong, steady, building, attention }

/// A transparent 0–100 score. Each part is worth [partMax] points; the total is scaled to the
/// parts that could be measured, and needs at least [minParts] of them.
@immutable
class HealthScore {
  const HealthScore({required this.components, required this.months});

  static const int partMax = 25;
  static const int minParts = 2;

  final List<HealthComponent> components;

  /// The complete months the score is based on (0 = not enough history).
  final int months;

  List<HealthComponent> get available => [
    for (final c in components)
      if (c.isAvailable) c,
  ];

  /// 0–100, or null when fewer than [minParts] parts could be measured.
  int? get total {
    final parts = available;
    if (months == 0 || parts.length < minParts) return null;
    final points = parts.fold(0, (sum, c) => sum + c.points!);
    final max = partMax * parts.length;
    return (points * 100 + max ~/ 2) ~/ max;
  }

  HealthBand? get band {
    final t = total;
    if (t == null) return null;
    if (t >= 80) return HealthBand.strong;
    if (t >= 60) return HealthBand.steady;
    if (t >= 40) return HealthBand.building;
    return HealthBand.attention;
  }

  HealthComponent part(HealthPart p) => components.firstWhere((c) => c.part == p);
}

/// Works out the health score. Pure Dart, integer maths only.
///
/// - Savings rate: (income − expenses) ÷ income, averaged over the months; 20% or more scores in
///   full, 0% or less scores nothing, linear between.
/// - Debt load: monthly debt payments ÷ monthly income; 10% or less scores in full, 50% or more
///   scores nothing. No debts scores in full.
/// - Emergency fund: spendable balance ÷ average monthly expenses; 6 months or more scores in full.
/// - Budgets: the share of budgets kept (not over their limit) in those months.
abstract final class HealthEngine {
  /// Complete budget months looked at.
  static const int months = 3;

  static const int savingsFullBp = 2000;
  static const int debtFullBp = 1000;
  static const int debtZeroBp = 5000;
  static const int emergencyFullHundredths = 600;

  static HealthScore compute({
    required List<MonthFlow> history,
    required int spendableSen,
    required bool hasDebts,
    required int monthlyDebtPaymentsSen,
    required int budgetsChecked,
    required int budgetsKept,
  }) {
    if (history.isEmpty) {
      return const HealthScore(
        months: 0,
        components: [
          HealthComponent.unavailable(HealthPart.savingsRate),
          HealthComponent.unavailable(HealthPart.debtLoad),
          HealthComponent.unavailable(HealthPart.emergencyFund),
          HealthComponent.unavailable(HealthPart.budgets),
        ],
      );
    }
    final n = history.length;
    final income = history.fold(0, (sum, m) => sum + m.incomeSen) ~/ n;
    final expense = history.fold(0, (sum, m) => sum + m.expenseSen) ~/ n;
    return HealthScore(
      months: n,
      components: [
        savingsRate(incomeSen: income, expenseSen: expense),
        debtLoad(incomeSen: income, hasDebts: hasDebts, paymentsSen: monthlyDebtPaymentsSen),
        emergencyFund(spendableSen: spendableSen, monthlyExpenseSen: expense),
        budgets(checked: budgetsChecked, kept: budgetsKept),
      ],
    );
  }

  static HealthComponent savingsRate({required int incomeSen, required int expenseSen}) {
    if (incomeSen <= 0) return const HealthComponent.unavailable(HealthPart.savingsRate);
    final bp = (incomeSen - expenseSen) * 10000 ~/ incomeSen;
    final points = (bp * HealthScore.partMax ~/ savingsFullBp).clamp(0, HealthScore.partMax);
    return HealthComponent(part: HealthPart.savingsRate, points: points, value: bp);
  }

  static HealthComponent debtLoad({
    required int incomeSen,
    required bool hasDebts,
    required int paymentsSen,
  }) {
    if (!hasDebts || paymentsSen <= 0) {
      return const HealthComponent(part: HealthPart.debtLoad, points: HealthScore.partMax, value: 0);
    }
    if (incomeSen <= 0) return const HealthComponent.unavailable(HealthPart.debtLoad);
    final bp = paymentsSen * 10000 ~/ incomeSen;
    final int points;
    if (bp <= debtFullBp) {
      points = HealthScore.partMax;
    } else if (bp >= debtZeroBp) {
      points = 0;
    } else {
      points = (debtZeroBp - bp) * HealthScore.partMax ~/ (debtZeroBp - debtFullBp);
    }
    return HealthComponent(part: HealthPart.debtLoad, points: points, value: bp);
  }

  static HealthComponent emergencyFund({required int spendableSen, required int monthlyExpenseSen}) {
    if (monthlyExpenseSen <= 0) return const HealthComponent.unavailable(HealthPart.emergencyFund);
    final balance = spendableSen < 0 ? 0 : spendableSen;
    final hundredths = balance * 100 ~/ monthlyExpenseSen;
    final points = (hundredths * HealthScore.partMax ~/ emergencyFullHundredths).clamp(
      0,
      HealthScore.partMax,
    );
    return HealthComponent(part: HealthPart.emergencyFund, points: points, value: hundredths);
  }

  static HealthComponent budgets({required int checked, required int kept}) {
    if (checked <= 0) return const HealthComponent.unavailable(HealthPart.budgets);
    return HealthComponent(
      part: HealthPart.budgets,
      points: kept * HealthScore.partMax ~/ checked,
      value: kept * 100 ~/ checked,
    );
  }
}
