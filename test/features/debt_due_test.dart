import 'package:flutter_test/flutter_test.dart';
import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/bills/domain/recurrence.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';

void main() {
  // Due on the 15th of every month.
  final monthly = PaymentSchedule(anchor: DateTime(2000, 1, 15), frequency: Frequency.monthly, interval: 1);

  DueState? due({
    PaymentSchedule? schedule,
    int? requiredSen = 50000,
    int outstanding = 1000000,
    DateTime? trackedFrom,
    List<RepaymentEvent> paid = const [],
    required DateTime today,
  }) => DueTracker.evaluate(
    schedule: schedule ?? monthly,
    requiredSen: requiredSen,
    outstandingSen: outstanding,
    // By default due dates from 15 December are checked.
    trackedFrom: trackedFrom ?? DateTime(2026, 11, 20),
    repayments: paid,
    today: today,
  );

  group('PaymentSchedule', () {
    test('finds the last due date on or before a day', () {
      expect(monthly.at(monthly.lastIndexOnOrBefore(DateTime(2026, 12, 15))), DateTime(2026, 12, 15));
      expect(monthly.at(monthly.lastIndexOnOrBefore(DateTime(2026, 12, 14))), DateTime(2026, 11, 15));
      expect(monthly.lastIndexOnOrBefore(DateTime(1999, 12, 31)), -1);
    });

    test('the 31st falls on the last day of short months and comes back', () {
      final s = PaymentSchedule(anchor: DateTime(2000, 1, 31), frequency: Frequency.monthly, interval: 1);
      expect(s.at(s.lastIndexOnOrBefore(DateTime(2027, 2, 28))), DateTime(2027, 2, 28));
      expect(s.at(s.lastIndexOnOrBefore(DateTime(2027, 2, 27))), DateTime(2027, 1, 31));
      expect(s.at(s.lastIndexOnOrBefore(DateTime(2027, 3, 31))), DateTime(2027, 3, 31));
    });

    test('every two weeks and quarterly', () {
      final biweekly = PaymentSchedule(
        anchor: DateTime(2026, 1, 2),
        frequency: Frequency.weekly,
        interval: 2,
      );
      expect(biweekly.at(biweekly.lastIndexOnOrBefore(DateTime(2026, 1, 29))), DateTime(2026, 1, 16));
      final quarterly = PaymentSchedule(
        anchor: DateTime(2026, 2, 10),
        frequency: Frequency.monthly,
        interval: 3,
      );
      expect(quarterly.at(quarterly.lastIndexOnOrBefore(DateTime(2026, 12, 1))), DateTime(2026, 11, 10));
    });
  });

  group('DueTracker', () {
    test('paid on time: next due is next month', () {
      final d = due(paid: [RepaymentEvent(DateTime(2026, 12, 14), 50000)], today: DateTime(2026, 12, 20))!;
      expect(d.isOverdue, isFalse);
      expect(d.nextDue, DateTime(2027, 1, 15));
      expect(d.nextAmountSen, 50000);
    });

    test('nothing paid after the due date: overdue with the amount still owed', () {
      final d = due(paid: [RepaymentEvent(DateTime(2026, 11, 15), 50000)], today: DateTime(2026, 12, 20))!;
      expect(d.isOverdue, isTrue);
      expect(d.overdueSince, DateTime(2026, 12, 15));
      expect(d.overdueCount, 1);
      expect(d.overdueSen, 50000);
      expect(d.nextDue, DateTime(2027, 1, 15));
    });

    test('a late payment clears what is overdue', () {
      final d = due(
        paid: [
          RepaymentEvent(DateTime(2026, 10, 15), 50000),
          RepaymentEvent(DateTime(2026, 11, 15), 50000),
          RepaymentEvent(DateTime(2026, 12, 18), 50000),
        ],
        today: DateTime(2026, 12, 20),
      )!;
      expect(d.isOverdue, isFalse);
      expect(d.nextDue, DateTime(2027, 1, 15));
    });

    test('a partial payment leaves the rest due', () {
      final d = due(
        paid: [RepaymentEvent(DateTime(2026, 11, 15), 50000), RepaymentEvent(DateTime(2026, 12, 10), 20000)],
        today: DateTime(2026, 12, 12),
      )!;
      expect(d.isOverdue, isFalse);
      expect(d.nextDue, DateTime(2026, 12, 15));
      expect(d.nextAmountSen, 30000);
    });

    test('due today, then overdue the day after', () {
      final paid = [RepaymentEvent(DateTime(2026, 11, 15), 50000)];
      expect(due(paid: paid, today: DateTime(2026, 12, 15))!.dueToday, isTrue);
      expect(due(paid: paid, today: DateTime(2026, 12, 16))!.isOverdue, isTrue);
    });

    test('paying more than required goes to the balance, it does not skip next month', () {
      final d = due(
        paid: [RepaymentEvent(DateTime(2026, 11, 15), 50000), RepaymentEvent(DateTime(2026, 12, 1), 200000)],
        today: DateTime(2026, 12, 20),
      )!;
      expect(d.isOverdue, isFalse);
      expect(d.nextDue, DateTime(2027, 1, 15));
      expect(d.nextAmountSen, 50000);
    });

    test('one payment can clear two missed months', () {
      final from = DateTime(2026, 10, 20);
      final d = due(
        trackedFrom: from,
        paid: [RepaymentEvent(DateTime(2026, 10, 15), 50000), RepaymentEvent(DateTime(2026, 12, 19), 100000)],
        today: DateTime(2026, 12, 20),
      )!;
      expect(d.isOverdue, isFalse);
      final missed = due(
        trackedFrom: from,
        paid: [RepaymentEvent(DateTime(2026, 10, 15), 50000)],
        today: DateTime(2026, 12, 20),
      )!;
      expect(missed.overdueCount, 2);
      expect(missed.overdueSince, DateTime(2026, 11, 15));
      expect(missed.overdueSen, 100000);
    });

    test('due dates before the balance was set are not overdue', () {
      final d = due(trackedFrom: DateTime(2026, 12, 16), today: DateTime(2026, 12, 20))!;
      expect(d.isOverdue, isFalse);
      expect(d.nextDue, DateTime(2027, 1, 15));
    });

    test('the amount due never exceeds what is owed; nothing is due once settled', () {
      final d = due(
        outstanding: 12000,
        paid: [RepaymentEvent(DateTime(2026, 11, 15), 50000)],
        today: DateTime(2026, 12, 20),
      )!;
      expect(d.overdueSen, 12000);
      expect(d.nextAmountSen, 12000);
      expect(due(outstanding: 0, today: DateTime(2026, 12, 20)), isNull);
    });

    test('without a payment amount any repayment counts', () {
      final d = due(
        requiredSen: null,
        paid: [RepaymentEvent(DateTime(2026, 12, 1), 100)],
        today: DateTime(2026, 12, 20),
      )!;
      expect(d.isOverdue, isFalse);
      expect(d.nextAmountSen, isNull);
    });

    test('a first due date in the future is next', () {
      final s = PaymentSchedule(anchor: DateTime(2027, 2, 1), frequency: Frequency.weekly, interval: 1);
      final d = due(schedule: s, today: DateTime(2026, 12, 20))!;
      expect(d.nextDue, DateTime(2027, 2, 1));
      expect(d.daysUntilNext, 43);
    });
  });

  group('monthly equivalent', () {
    tearDown(() => Money.currency = Currency.myr);

    test('weekly, fortnightly, quarterly and yearly payments, rounded up', () {
      expect(Debt.monthlyEquivalent(10000, Frequency.weekly, 1), 43334);
      expect(Debt.monthlyEquivalent(10000, Frequency.weekly, 2), 21667);
      expect(Debt.monthlyEquivalent(30000, Frequency.monthly, 3), 10000);
      expect(Debt.monthlyEquivalent(120001, Frequency.yearly, 1), 10001);
    });

    test('currencies without decimals round up to a whole unit', () {
      Money.currency = Currency.all.firstWhere((c) => c.code == 'IDR');
      expect(Debt.monthlyEquivalent(10000, Frequency.weekly, 1) % 100, 0);
      expect(Debt.monthlyEquivalent(10000, Frequency.weekly, 1), 43400);
    });
  });
}
