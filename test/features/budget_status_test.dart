import 'package:mybudgetly/features/budgets/domain/budget.dart';
import 'package:flutter_test/flutter_test.dart';

Budget budget({int sen = 100000, bool rollover = false, int startYear = 2026, int startMonth = 10}) => Budget(
  id: 1,
  category: null,
  amountSen: sen,
  rollover: rollover,
  startMonth: (year: startYear, month: startMonth),
);

void main() {
  const dec = (year: 2026, month: 12);

  group('levels and percent', () {
    BudgetStatus status(int spent) => BudgetMonths.status(budget(), dec, {202612: spent});

    test('on track below 80%', () {
      expect(status(0).level, BudgetLevel.onTrack);
      expect(status(79999).level, BudgetLevel.onTrack);
      expect(status(0).percentUsed, 0);
    });

    test('warning from exactly 80% up to the limit', () {
      expect(status(80000).level, BudgetLevel.warning);
      expect(status(100000).level, BudgetLevel.warning);
      expect(status(80000).percentUsed, 80);
    });

    test('over once spending exceeds the limit', () {
      final s = status(100001);
      expect(s.level, BudgetLevel.over);
      expect(s.remainingSen, -1);
      expect(s.progress, 1);
    });
  });

  group('rollover', () {
    test('without rollover each month starts fresh', () {
      final s = BudgetMonths.status(budget(), dec, {202610: 10000, 202611: 250000, 202612: 5000});
      expect(s.carrySen, 0);
      expect(s.limitSen, 100000);
    });

    test('carries unspent and overspent amounts cumulatively', () {
      // Oct: limit 1000.00, spent 600.00 -> carry +400.00
      // Nov: limit 1400.00, spent 1500.00 -> carry -100.00
      // Dec: limit 900.00
      final s = BudgetMonths.status(budget(rollover: true), dec, {
        202610: 60000,
        202611: 150000,
        202612: 20000,
      });
      expect(s.carrySen, -10000);
      expect(s.limitSen, 90000);
      expect(s.remainingSen, 70000);
    });

    test('first month has no carry', () {
      final s = BudgetMonths.status(budget(rollover: true, startMonth: 12), dec, {202611: 999});
      expect(s.carrySen, 0);
    });

    test('works across a year boundary', () {
      final s = BudgetMonths.status(
        budget(rollover: true, startYear: 2026, startMonth: 12),
        (year: 2027, month: 1),
        {202612: 30000},
      );
      expect(s.carrySen, 70000);
    });

    test('a negative effective limit counts as over once anything is spent', () {
      final s = BudgetMonths.status(budget(sen: 1000, rollover: true, startMonth: 11), dec, {
        202611: 5000,
        202612: 1,
      });
      expect(s.limitSen, -3000);
      expect(s.level, BudgetLevel.over);
      expect(s.percentUsed, 100);
    });
  });

  test('daily allowance only for the current month, counting today', () {
    final s = BudgetMonths.status(budget(), dec, {202612: 38000});
    // RM 620.00 left on 16 Dec: 16 days remain (16..31), floor(62000/16) = 3875.
    expect(s.dailyAllowanceSen(DateTime(2026, 12, 16, 22)), 3875);
    expect(s.daysLeftInMonth(DateTime(2026, 12, 31)), 1);
    expect(s.dailyAllowanceSen(DateTime(2027, 1, 2)), isNull);
    final over = BudgetMonths.status(budget(), dec, {202612: 200000});
    expect(over.dailyAllowanceSen(DateTime(2026, 12, 16)), isNull);
  });

  test('appliesTo respects the start month', () {
    final b = budget(startMonth: 12);
    expect(b.appliesTo(dec), isTrue);
    expect(b.appliesTo((year: 2026, month: 11)), isFalse);
    expect(b.appliesTo((year: 2027, month: 1)), isTrue);
  });
}
