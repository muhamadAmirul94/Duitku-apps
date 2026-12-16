import 'package:mybudgetly/core/utils/date_utils.dart';
import 'package:mybudgetly/features/bills/domain/bill.dart';
import 'package:mybudgetly/features/bills/domain/recurrence.dart';
import 'package:mybudgetly/features/bills/domain/reminder_plan.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _category = Category(
  id: 1,
  type: TransactionType.expense,
  systemKey: 'bills',
  customName: null,
  iconKey: 'bills',
  color: Color(0xFFEF4444),
);
const _wallet = Wallet(
  id: 1,
  kind: WalletKind.cash,
  systemKey: 'cash',
  customName: null,
  color: Color(0xFF10B981),
  openingBalanceSen: 0,
);

Bill bill({
  int id = 1,
  required DateTime start,
  Frequency frequency = Frequency.monthly,
  int interval = 1,
  int nextIndex = 0,
  int? remind = 1,
  bool active = true,
}) => Bill(
  id: id,
  type: TransactionType.expense,
  name: 'TNB',
  amountSen: 15000,
  category: _category,
  wallet: _wallet,
  frequency: frequency,
  interval: interval,
  startDate: start,
  nextIndex: nextIndex,
  remindDaysBefore: remind,
  isActive: active,
);

void main() {
  group('Recurrence', () {
    DateTime occ(DateTime start, Frequency f, int interval, int i) =>
        Recurrence.occurrence(start, f, interval, i);

    test('monthly keeps the day and clamps short months', () {
      final start = DateTime(2027, 1, 31);
      expect(occ(start, Frequency.monthly, 1, 1), DateTime(2027, 2, 28));
      expect(occ(start, Frequency.monthly, 1, 2), DateTime(2027, 3, 31));
      expect(occ(start, Frequency.monthly, 1, 3), DateTime(2027, 4, 30));
      expect(occ(DateTime(2028, 1, 31), Frequency.monthly, 1, 1), DateTime(2028, 2, 29));
      expect(occ(start, Frequency.monthly, 1, 11), DateTime(2027, 12, 31));
      expect(occ(start, Frequency.monthly, 1, 12), DateTime(2028, 1, 31));
    });

    test('every N months and years', () {
      final start = DateTime(2026, 11, 15);
      expect(occ(start, Frequency.monthly, 3, 1), DateTime(2027, 2, 15));
      expect(occ(start, Frequency.monthly, 3, 4), DateTime(2027, 11, 15));
      expect(occ(DateTime(2028, 2, 29), Frequency.yearly, 1, 1), DateTime(2029, 2, 28));
      expect(occ(DateTime(2028, 2, 29), Frequency.yearly, 1, 4), DateTime(2032, 2, 29));
      expect(occ(start, Frequency.yearly, 2, 1), DateTime(2028, 11, 15));
    });

    test('weekly crosses months and years', () {
      final start = DateTime(2026, 12, 24);
      expect(occ(start, Frequency.weekly, 1, 1), DateTime(2026, 12, 31));
      expect(occ(start, Frequency.weekly, 1, 2), DateTime(2027, 1, 7));
      expect(occ(start, Frequency.weekly, 2, 1), DateTime(2027, 1, 7));
    });

    test('date keys and day differences', () {
      expect(AppDates.dateKey(DateTime(2026, 12, 5, 23, 59)), 20261205);
      expect(AppDates.fromDateKey(20270228), DateTime(2027, 2, 28));
      expect(AppDates.daysBetween(DateTime(2026, 12, 31, 23), DateTime(2027, 1, 1, 1)), 1);
      expect(AppDates.daysBetween(DateTime(2027, 3, 1), DateTime(2027, 2, 27)), -2);
    });
  });

  group('Bill timing', () {
    final today = DateTime(2026, 12, 16);

    test('next due follows paid occurrences', () {
      final b = bill(start: DateTime(2026, 10, 20), nextIndex: 2);
      expect(b.nextDue, DateTime(2026, 12, 20));
      expect(b.followingDue, DateTime(2027, 1, 20));
      expect(b.daysUntilDue(today), 4);
      expect(b.timing(today), BillTiming.soon);
    });

    test('overdue, today, soon and later', () {
      expect(bill(start: DateTime(2026, 12, 15)).timing(today), BillTiming.overdue);
      expect(bill(start: DateTime(2026, 12, 16)).timing(today), BillTiming.today);
      expect(bill(start: DateTime(2026, 12, 23)).timing(today), BillTiming.soon);
      expect(bill(start: DateTime(2026, 12, 24)).timing(today), BillTiming.later);
    });
  });

  group('ReminderPlanner', () {
    test('reminds at 9:00 the chosen number of days before', () {
      final plan = ReminderPlanner.plan([
        bill(start: DateTime(2026, 12, 25), remind: 3),
      ], DateTime(2026, 12, 16, 20));
      expect(plan.single.at, DateTime(2026, 12, 22, 9));
      expect(plan.single.daysBefore, 3);
    });

    test('on-the-day reminders and missed reminder days', () {
      final now = DateTime(2026, 12, 16, 20);
      // Reminder day already passed: next 9:00, still before the due date.
      final late = ReminderPlanner.plan([bill(start: DateTime(2026, 12, 18), remind: 7)], now);
      expect(late.single.at, DateTime(2026, 12, 17, 9));
      expect(late.single.daysBefore, 1);
      // Due today after 9:00: nothing (the user is in the app now).
      expect(ReminderPlanner.plan([bill(start: DateTime(2026, 12, 16), remind: 0)], now), isEmpty);
      // Due today, before 9:00: reminder at 9:00.
      final morning = ReminderPlanner.plan([
        bill(start: DateTime(2026, 12, 16), remind: 0),
      ], DateTime(2026, 12, 16, 7));
      expect(morning.single.at, DateTime(2026, 12, 16, 9));
      expect(morning.single.daysBefore, 0);
    });

    test('skips paused, reminder-less and overdue bills, and sorts by time', () {
      final now = DateTime(2026, 12, 16, 8);
      final plan = ReminderPlanner.plan([
        bill(id: 1, start: DateTime(2026, 12, 30), remind: 1),
        bill(id: 2, start: DateTime(2026, 12, 20), remind: 1, active: false),
        bill(id: 3, start: DateTime(2026, 12, 20), remind: null),
        bill(id: 4, start: DateTime(2026, 12, 10), remind: 1),
        bill(id: 5, start: DateTime(2026, 12, 20), remind: 1),
      ], now);
      expect(plan.map((r) => r.bill.id), [5, 1]);
    });

    test('plans for the next unpaid occurrence', () {
      final plan = ReminderPlanner.plan([
        bill(start: DateTime(2026, 11, 5), nextIndex: 2, remind: 1),
      ], DateTime(2026, 12, 16));
      expect(plan.single.at, DateTime(2027, 1, 4, 9));
    });
  });
}
