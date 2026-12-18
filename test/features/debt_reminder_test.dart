import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/debts/domain/debt_reminders.dart';
import 'package:mybudgetly/features/shell/presentation/home_shell.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/seed.dart';
import '../helpers/test_app.dart';

const _category = Category(
  id: 15,
  type: TransactionType.expense,
  systemKey: 'debt_out',
  customName: null,
  iconKey: 'debt',
  color: Color(0xFF000000),
);
const _wallet = Wallet(
  id: 1,
  kind: WalletKind.cash,
  systemKey: 'cash',
  customName: null,
  color: Color(0xFF000000),
  openingBalanceSen: 0,
);

DebtStatus _status(int id, {int owed = 100000, DueState? due, bool archived = false, bool lent = false}) =>
    DebtStatus(
      debt: Debt(
        id: id,
        direction: lent ? DebtDirection.lent : DebtDirection.borrowed,
        kind: DebtKind.personal,
        name: 'Secret loan $id',
        plan: DebtPlan.flexible,
        balanceSen: owed,
        originalSen: owed,
        balanceAt: DateTime(2027),
        rateBp: 0,
        principalSen: null,
        termMonths: null,
        paymentSen: 10000,
        dueDay: 20,
        category: _category,
        wallet: _wallet,
        cardWallet: null,
        creditLimitSen: null,
        isArchived: archived,
      ),
      outstandingSen: owed,
      paidThisMonth: false,
      due: due,
    );

void main() {
  final now = DateTime(2027, 3, 10, 12);
  final today = DateTime(2027, 3, 10);
  DueState dueOn(DateTime next, {DateTime? overdueSince}) => DueState(
    nextDue: next,
    nextAmountSen: 10000,
    today: today,
    overdueSince: overdueSince,
    overdueCount: 1,
  );

  group('DebtReminderSettings', () {
    test('round trip and defaults for anything missing or broken', () {
      const s = DebtReminderSettings(
        daysBefore: {7, 1},
        weeklySummary: true,
        weekday: DateTime.monday,
        salaryDay: 25,
        hour: 8,
        showNames: true,
      );
      expect(DebtReminderSettings.fromJson(s.toJson()), s);
      expect(DebtReminderSettings.fromJson(null), const DebtReminderSettings());
      expect(DebtReminderSettings.fromJson('not json'), const DebtReminderSettings());
      final odd = DebtReminderSettings.fromJson('{"daysBefore":[2,3],"hour":40,"salaryDay":0}');
      expect(odd.daysBefore, {3});
      expect(odd.hour, 9);
      expect(odd.salaryDay, isNull);
      // Names are hidden unless the user asks for them.
      expect(const DebtReminderSettings().showNames, isFalse);
    });
  });

  group('DebtReminderPlanner', () {
    List<DebtNotice> plan(
      List<DebtStatus> debts, {
      DebtReminderSettings settings = const DebtReminderSettings(daysBefore: {7, 3, 1}),
      bool premium = true,
    }) => DebtReminderPlanner.plan(debts: debts, settings: settings, now: now, premium: premium);

    test('7, 3 and 1 day before, on the day, and after the due date, at the chosen hour', () {
      final notices = plan([_status(1, due: dueOn(DateTime(2027, 3, 20)))]);
      final debtNotices = notices.where((n) => n.debt != null).toList();
      expect(debtNotices.map((n) => (n.kind, n.at)), [
        (DebtNoticeKind.before, DateTime(2027, 3, 13, 9)),
        (DebtNoticeKind.before, DateTime(2027, 3, 17, 9)),
        (DebtNoticeKind.before, DateTime(2027, 3, 19, 9)),
        (DebtNoticeKind.dueToday, DateTime(2027, 3, 20, 9)),
        (DebtNoticeKind.overdue, DateTime(2027, 3, 21, 9)),
        (DebtNoticeKind.overdue, DateTime(2027, 3, 23, 9)),
        (DebtNoticeKind.overdue, DateTime(2027, 3, 27, 9)),
      ]);
      // Every id is unique, so nothing is scheduled twice.
      expect(notices.map((n) => n.id).toSet(), hasLength(notices.length));
    });

    test('times already past are skipped; a missed payment gets reminders after it', () {
      final notices = plan([
        _status(1, due: dueOn(DateTime(2027, 4, 5), overdueSince: DateTime(2027, 3, 5))),
      ]);
      final overdue = notices.where((n) => n.kind == DebtNoticeKind.overdue).map((n) => n.at);
      expect(overdue, [DateTime(2027, 3, 12, 9)]);
      expect(notices.every((n) => n.at.isAfter(now)), isTrue);
    });

    test('nothing for settled, archived or lent debts, or debts without a due date', () {
      expect(
        plan([
          _status(1, owed: 0, due: dueOn(DateTime(2027, 3, 20))),
          _status(2, archived: true, due: dueOn(DateTime(2027, 3, 20))),
          _status(3, lent: true, due: dueOn(DateTime(2027, 3, 20))),
          _status(4),
        ]).where((n) => n.debt != null),
        isEmpty,
      );
    });

    test('summaries: weekly and monthly need Premium; salary day for everyone', () {
      const settings = DebtReminderSettings(
        daysBefore: {},
        onDueDay: false,
        overdue: false,
        weeklySummary: true,
        salaryDay: 31,
      );
      final debts = [_status(1, due: dueOn(DateTime(2027, 3, 20)))];
      final premium = plan(debts, settings: settings);
      expect(premium.map((n) => (n.kind, n.at)), [
        (DebtNoticeKind.weekly, DateTime(2027, 3, 14, 9)),
        (DebtNoticeKind.salary, DateTime(2027, 3, 31, 9)),
        (DebtNoticeKind.monthly, DateTime(2027, 4, 1, 9)),
      ]);
      final free = plan(debts, settings: settings, premium: false);
      expect(free.map((n) => n.kind), [DebtNoticeKind.salary]);
    });

    test('a salary day past the end of the month falls on its last day', () {
      const settings = DebtReminderSettings(
        daysBefore: {},
        onDueDay: false,
        overdue: false,
        monthlyPlan: false,
        salaryDay: 31,
      );
      final later = DebtReminderPlanner.plan(
        debts: [_status(1, due: dueOn(DateTime(2027, 4, 20)))],
        settings: settings,
        now: DateTime(2027, 4, 1),
        premium: true,
      );
      expect(later.single.at, DateTime(2027, 4, 30, 9));
    });
  });

  group('in the app', () {
    late Database db;
    late FakeReminderScheduler reminders;

    setUp(() async {
      db = await openTestDatabase();
      reminders = FakeReminderScheduler();
      await seedFinances(db);
    });
    tearDown(() => db.close());

    Future<int> addDebt({int sen = 100000, int? dueDay = 20, String name = 'Pinjaman Pak Long'}) async =>
        DebtRepository(db).create(
          DebtDraft(
            direction: DebtDirection.borrowed,
            kind: DebtKind.person,
            name: name,
            plan: DebtPlan.flexible,
            categoryId: (await db.query('categories', where: "system_key = 'debt_out'")).first['id']! as int,
            walletId: kCashWalletId,
            balanceSen: sen,
            paymentSen: 10000,
            dueDay: dueDay,
          ),
        );

    testWidgets('debt reminders carry no amounts or names, and a debt bill is not announced twice', (
      tester,
    ) async {
      final id = await addDebt();
      await DebtRepository(db).createReminder(id, now: now);
      await pumpApp(tester, db, now: now, reminders: reminders);
      await passSplash(tester);

      final forDebt = reminders.scheduled.where((r) => r.route == '/debt/$id').toList();
      expect(forDebt, isNotEmpty);
      for (final r in reminders.scheduled) {
        expect('${r.title} ${r.body}', isNot(contains('RM')));
        expect('${r.title} ${r.body}', isNot(contains('Pak Long')));
      }
      // The reminder bill linked to the debt gets no bill reminder of its own.
      expect(reminders.scheduled.where((r) => r.title == 'Pinjaman Pak Long'), isEmpty);
    });

    testWidgets('paying a debt in full celebrates once and stops its reminders', (tester) async {
      final id = await addDebt(sen: 10000);
      await pumpApp(tester, db, now: now, reminders: reminders);
      await passSplash(tester);
      expect(reminders.shown, isEmpty);
      expect(reminders.scheduled.where((r) => r.route == '/debt/$id'), isNotEmpty);

      await tester.runAsync(
        () => DebtRepository(db).pay(id, amountSen: 10000, walletId: kCashWalletId, paidAt: now),
      );
      await bumpData(tester);
      expect(reminders.shown.map((r) => r.title), ['Debt settled! 🎉']);
      expect(reminders.shown.single.body, isNot(contains('Pak Long')));
      expect(reminders.scheduled.where((r) => r.route == '/debt/$id'), isEmpty);

      // Nothing new on the next change.
      await bumpData(tester);
      expect(reminders.shown, hasLength(1));
    });

    testWidgets('reminders can be turned off and re-timed, and archived debts are dropped', (tester) async {
      final id = await addDebt();
      await DebtRepository(db).saveReminderSettings(
        const DebtReminderSettings(
          daysBefore: {},
          onDueDay: true,
          overdue: false,
          monthlyPlan: false,
          hour: 7,
        ),
      );
      await pumpApp(tester, db, now: now, reminders: reminders);
      await passSplash(tester);
      final debtReminders = reminders.scheduled.where((r) => r.route == '/debt/$id').toList();
      expect(debtReminders.map((r) => r.at), [DateTime(2027, 3, 20, 7)]);

      await tester.runAsync(() => DebtRepository(db).setArchived(id, true));
      await bumpData(tester);
      expect(reminders.scheduled.where((r) => r.route == '/debt/$id'), isEmpty);
    });

    testWidgets('tapping a debt notification opens the debt; unknown routes are ignored', (tester) async {
      final id = await addDebt();
      await pumpApp(tester, db, now: now, reminders: reminders);
      await passSplash(tester);
      reminders.tapController.add('/settings/../backup');
      await tester.pumpAndSettle();
      expect(find.text('Pinjaman Pak Long'), findsNothing);
      reminders.tapController.add('/debt/$id');
      await tester.pumpAndSettle();
      expect(find.text('Pinjaman Pak Long'), findsWidgets);
    });

    testWidgets('a notification that started the app opens its screen after the splash', (tester) async {
      final id = await addDebt();
      reminders.launchRoute = '/debt/$id';
      await pumpApp(tester, db, now: now, reminders: reminders);
      await passSplash(tester);
      await tester.pumpAndSettle();
      expect(find.text('Pinjaman Pak Long'), findsWidgets);
    });

    test('allowed notification routes', () {
      expect(isNotificationRoute('/debt/12'), isTrue);
      expect(isNotificationRoute('/debts'), isTrue);
      expect(isNotificationRoute('/debts/planner'), isTrue);
      expect(isNotificationRoute('/bills'), isTrue);
      expect(isNotificationRoute('/backup'), isFalse);
      expect(isNotificationRoute('/debt/1/edit'), isFalse);
      expect(isNotificationRoute('https://example.com'), isFalse);
    });
  });
}
