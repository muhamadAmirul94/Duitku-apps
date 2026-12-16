import 'package:mybudgetly/features/debts/domain/payoff.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FlatLoan', () {
    test('RM 50,000 at 3.5% flat over 5 years', () {
      const p = 5000000;
      expect(FlatLoan.totalInterest(principalSen: p, rateBp: 350, months: 60), 875000);
      expect(FlatLoan.totalPayable(principalSen: p, rateBp: 350, months: 60), 5875000);
      // 58,750 / 60 = 979.1666..., rounded up to the sen.
      expect(FlatLoan.instalment(principalSen: p, rateBp: 350, months: 60), 97917);
      expect(FlatLoan.remaining(principalSen: p, rateBp: 350, months: 60, paid: 12), 5875000 - 12 * 97917);
      // The last instalment is smaller and nothing is left after the term.
      expect(FlatLoan.remaining(principalSen: p, rateBp: 350, months: 60, paid: 59), 5875000 - 59 * 97917);
      expect(FlatLoan.remaining(principalSen: p, rateBp: 350, months: 60, paid: 60), 0);
    });

    test('interest-free instalments', () {
      expect(FlatLoan.totalPayable(principalSen: 30000, rateBp: 0, months: 3), 30000);
      expect(FlatLoan.instalment(principalSen: 30000, rateBp: 0, months: 3), 10000);
      expect(FlatLoan.instalment(principalSen: 10000, rateBp: 0, months: 3), 3334);
    });
  });

  test('monthly interest rounds to the nearest sen', () {
    // RM 1,000 at 18% a year = RM 15.00 a month.
    expect(monthlyInterest(100000, 1800), 1500);
    expect(monthlyInterest(12345, 1800), 185); // 185.175
    expect(monthlyInterest(12345, 0), 0);
  });

  group('PayoffPlanner', () {
    test('a single interest-free debt', () {
      final r = PayoffPlanner.simulate([
        const PlanDebt(id: 1, balanceSen: 100000, paymentSen: 30000),
      ], recordRows: true);
      expect(r.finished, isTrue);
      expect(r.months, 4);
      expect(r.totalInterestSen, 0);
      expect(r.totalPaidSen, 100000);
      expect(r.rows.map((x) => x.paymentSen), [30000, 30000, 30000, 10000]);
      expect(r.rows.last.balanceAfterSen, 0);
      expect(r.payoffIndex, {1: 3});
    });

    test('interest on the balance', () {
      // RM 1,000 at 12% a year, RM 500 a month: 1010 - 500, 515.10 - 500, 15.25 - 15.25.
      final r = PayoffPlanner.simulate([
        const PlanDebt(id: 1, balanceSen: 100000, paymentSen: 50000, rateBp: 1200),
      ], recordRows: true);
      expect(r.months, 3);
      expect(r.rows.map((x) => x.interestSen), [1000, 510, 15]);
      expect(r.rows.map((x) => x.balanceAfterSen), [51000, 1510, 0]);
      expect(r.rows.last.paymentSen, 1510 + 15);
      expect(r.totalInterestSen, 1000 + 510 + 15);
    });

    test('a payment below the interest is never repaid', () {
      final r = PayoffPlanner.simulate([
        const PlanDebt(id: 1, balanceSen: 1000000, paymentSen: 10000, rateBp: 1800),
      ]);
      expect(r.finished, isFalse);
      expect(r.payoffIndex, isEmpty);
    });

    test('a debt already paid this month starts next month', () {
      final r = PayoffPlanner.simulate([
        const PlanDebt(id: 1, balanceSen: 20000, paymentSen: 10000, startOffset: 1),
      ], recordRows: true);
      expect(r.rows.map((x) => x.paymentSen), [0, 10000, 10000]);
      expect(r.months, 3);
    });

    const card = PlanDebt(id: 1, balanceSen: 300000, paymentSen: 15000, rateBp: 1800);
    const family = PlanDebt(id: 2, balanceSen: 50000, paymentSen: 10000);

    test('avalanche pays the highest rate first, snowball the smallest balance', () {
      expect(PayoffPlanner.order([family, card], PayoffStrategy.avalanche).map((d) => d.id), [1, 2]);
      expect(PayoffPlanner.order([card, family], PayoffStrategy.snowball).map((d) => d.id), [2, 1]);

      final avalanche = PayoffPlanner.simulate([card, family], extraSen: 20000);
      final snowball = PayoffPlanner.simulate(
        [card, family],
        strategy: PayoffStrategy.snowball,
        extraSen: 20000,
      );
      expect(avalanche.finished && snowball.finished, isTrue);
      expect(avalanche.totalInterestSen, lessThan(snowball.totalInterestSen));
      expect(snowball.payoffIndex[2]!, lessThan(avalanche.payoffIndex[2]!));
      // Everything owed plus interest is paid, nothing more.
      expect(avalanche.totalPaidSen, 350000 + avalanche.totalInterestSen);
    });

    test('rolling over freed payments and extra money finishes sooner', () {
      final minimumOnly = PayoffPlanner.simulate([card, family], rollover: false);
      final rolled = PayoffPlanner.simulate([card, family]);
      final extra = PayoffPlanner.simulate([card, family], extraSen: 20000);
      expect(rolled.months, lessThan(minimumOnly.months));
      expect(extra.months, lessThan(rolled.months));
      expect(extra.totalInterestSen, lessThan(rolled.totalInterestSen));
      expect(rolled.totalInterestSen, lessThan(minimumOnly.totalInterestSen));
    });
  });
}
