import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/app/routes.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt_reminders.dart';
import 'package:mybudgetly/features/debts/domain/payoff.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/demo_data.dart';
import '../helpers/test_app.dart';

/// Phase 11 screens with the demo household (2026-12-16): car loan (1) and PTPTN (2) are on time,
/// the personal loan (3) missed 10 December, Atome (4) is due on the 20th.
void main() {
  late Database db;
  late FakeReminderScheduler reminders;

  setUp(() async {
    db = await openTestDatabase();
    await seedDemo(db);
    reminders = FakeReminderScheduler();
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester, {PremiumStoreArg premium = PremiumStoreArg.premium}) async {
    await pumpApp(
      tester,
      db,
      now: demoNow,
      reminders: reminders,
      premiumStore: FakePremiumStore(owned: premium == PremiumStoreArg.premium),
    );
    await passSplash(tester);
  }

  GoRouter router(WidgetTester tester) => GoRouter.of(tester.element(find.byType(Scaffold).last));

  Future<void> open(WidgetTester tester, String route) async {
    unawaited(router(tester).push(route));
    await tester.pumpAndSettle();
  }

  Future<Map<String, Object?>> debtRow(int id) async =>
      (await db.query('debts', where: 'id = ?', whereArgs: [id])).single;

  Future<int> repayments(int id) async =>
      (await db.query('transactions', where: 'debt_id = ?', whereArgs: [id])).length;

  testWidgets('the dashboard lists overdue and upcoming payments and records one', (tester) async {
    await start(tester);
    await open(tester, Routes.debts);
    expect(find.byKey(const Key('overdueSection')), findsOneWidget);
    expect(find.byKey(const Key('upcomingSection')), findsOneWidget);
    expect(find.byKey(const Key('debtProgressText')), findsOneWidget);

    final before = await repayments(3);
    await tester.tap(find.byKey(const Key('duePay_3')));
    await tester.pumpAndSettle();
    // The missed payment is suggested.
    expect(find.widgetWithText(TextFormField, '450'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmDebtPayment')));
    await tester.pump();
    // A second tap while saving records nothing more.
    if (find.byKey(const Key('confirmDebtPayment')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('confirmDebtPayment')), warnIfMissed: false);
    }
    await tester.pumpAndSettle();
    expect(await repayments(3), before + 1);
    final tx = (await db.query('transactions', where: 'debt_id = ?', whereArgs: [3])).single;
    expect(tx['amount_sen'], 45000);
    expect(tx['type'], 'expense');
    // No longer overdue.
    expect(find.byKey(const Key('overdueSection')), findsNothing);
  });

  testWidgets('the detail screen shows the missed payment, archives and restores', (tester) async {
    await start(tester);
    await open(tester, Routes.debt(3));
    expect(find.byKey(const Key('debtState_overdue')), findsOneWidget);
    expect(find.byKey(const Key('debtOverdueText')), findsOneWidget);
    expect(find.textContaining('Bank Rakyat'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect((await debtRow(3))['is_archived'], 1);
    expect(find.text('This debt is archived'), findsOneWidget);
    expect(find.byKey(const Key('recordDebtPaymentButton')), findsNothing);
    await bumpData(tester);
    // Archived debts get no reminders.
    expect(
      reminders.scheduled.where(
        (r) => r.id >= DebtReminderPlanner.idBase + 3 * 16 && r.id < DebtReminderPlanner.idBase + 4 * 16,
      ),
      isEmpty,
    );

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore from archive'));
    await tester.pumpAndSettle();
    expect((await debtRow(3))['is_archived'], 0);
    expect(find.byKey(const Key('debtState_overdue')), findsOneWidget);
  });

  testWidgets('the form saves the creditor, schedule, extra-payment choice and notes', (tester) async {
    await start(tester);
    await open(tester, Routes.newDebt());
    await tester.tap(find.text('Family & friends'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('debtNameField')), 'Kereta abah');
    await tester.enterText(find.byKey(const Key('debtCreditorField')), 'Pak Long');
    await scrollTo(tester, find.byKey(const Key('debtBalanceField')));
    await tester.enterText(find.byKey(const Key('debtBalanceField')), '1000');
    await scrollTo(tester, find.byKey(const Key('debtOriginalField')));
    await tester.enterText(find.byKey(const Key('debtOriginalField')), '2500');
    await scrollTo(tester, find.byKey(const Key('debtPaymentField')));
    await tester.enterText(find.byKey(const Key('debtPaymentField')), '50');
    await scrollAndTap(tester, find.byKey(const Key('debtFrequencyField')));
    await tester.tap(find.text('Every 2 weeks').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('debtFirstDueField')), findsOneWidget);
    await scrollAndTap(tester, find.byKey(const Key('extraAllowedSwitch')));
    await scrollTo(tester, find.byKey(const Key('debtNoteField')));
    await tester.enterText(find.byKey(const Key('debtNoteField')), 'Bayar bila gaji masuk');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final row = (await db.query('debts', where: 'name = ?', whereArgs: ['Kereta abah'])).single;
    expect(row['creditor'], 'Pak Long');
    expect(row['original_sen'], 250000);
    expect(row['frequency'], 'weekly');
    expect(row['interval_count'], 2);
    // Default first due date: a week from today.
    expect(row['first_due'], 20261223);
    expect(row['extra_allowed'], 0);
    expect(row['note'], 'Bayar bila gaji masuk');
  });

  testWidgets('the planner recommends payments, compares strategies and saves your own order', (
    tester,
  ) async {
    await start(tester);
    await open(tester, Routes.payoffPlanner);
    expect(find.byKey(const Key('plannerProgress')), findsOneWidget);
    expect(find.byKey(const Key('recommendationCard')), findsOneWidget);
    // The missed personal loan payment comes first.
    expect(find.byKey(const Key('requiredPay_3_0')), findsOneWidget);
    expect(find.byKey(const Key('shortfallWarning')), findsNothing);

    await scrollTo(tester, find.byKey(const Key('strategySelector')));
    await tester.tap(find.text('Snowball'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dave Ramsey'), findsOneWidget);
    expect(find.textContaining('not affiliated'), findsOneWidget);

    await tester.tap(find.text('My order'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('manualOrder')));
    final order = PayoffPlanner.order((await _planDebts(db)), PayoffStrategy.manual);
    final first = order.first.id;
    await tester.tap(find.byKey(Key('moveDown_$first')));
    await tester.pumpAndSettle();
    expect((await debtRow(first))['priority'], 1);

    await scrollTo(tester, find.byKey(Key('extraAllowed_$first')));
    await tester.tap(find.byKey(Key('extraAllowed_$first')));
    await tester.pumpAndSettle();
    expect((await debtRow(first))['extra_allowed'], 0);

    await scrollTo(tester, find.byKey(const Key('strategyComparison')));
    expect(find.byKey(const Key('compareMinimum')), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('milestones')));
    await scrollTo(tester, find.byKey(const Key('whatIfCard')));
    await tester.tap(find.byKey(const Key('whatIf_50')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('whatIfResult')), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('repaymentCalendar')));
    await scrollTo(tester, find.byKey(const Key('plannerAssumptions')));

    await tester.tap(find.byKey(const Key('savePlanButton')));
    await tester.pumpAndSettle();
    expect((await DebtRepository(db).planSettings()).$1, PayoffStrategy.manual);
  });

  test('repaid by month buckets repayments and card payments into local months', () async {
    final months = await DebtRepository(db).repaidByMonth(demoNow);
    expect(months, hasLength(6));
    expect(months.first.$1, (year: 2026, month: 7));
    expect(months.last.$1, (year: 2026, month: 12));
    // Atome's November payment; nothing else repaid in the demo.
    expect(
      {for (final (m, sen) in months) m: sen},
      {
        (year: 2026, month: 7): 0,
        (year: 2026, month: 8): 0,
        (year: 2026, month: 9): 0,
        (year: 2026, month: 10): 0,
        (year: 2026, month: 11): 20000,
        (year: 2026, month: 12): 0,
      },
    );
    // A payment late on the last day of November stays in November; one on 1 December moves on.
    await DebtRepository(db).pay(4, amountSen: 5000, walletId: 2, paidAt: DateTime(2026, 11, 30, 23, 59));
    await DebtRepository(db).pay(4, amountSen: 7000, walletId: 2, paidAt: DateTime(2026, 12, 1, 0, 1));
    final after = {for (final (m, sen) in await DebtRepository(db).repaidByMonth(demoNow)) m: sen};
    expect(after[(year: 2026, month: 11)], 25000);
    expect(after[(year: 2026, month: 12)], 7000);
  });

  testWidgets('the planner shows what was repaid each month', (tester) async {
    await start(tester);
    await open(tester, Routes.payoffPlanner);
    await scrollTo(tester, find.byKey(const Key('repaidByMonthTotal')));
    expect(find.text('RM 200.00 repaid in the last six months'), findsOneWidget);
  });

  testWidgets('a shortfall warns instead of suggesting extra', (tester) async {
    // Empty every wallet: a big expense leaves nothing to pay with.
    final wallets = await db.query('wallets');
    for (final w in wallets) {
      await db.update('wallets', {'opening_balance_sen': -100000000}, where: 'id = ?', whereArgs: [w['id']]);
    }
    await start(tester);
    await open(tester, Routes.payoffPlanner);
    expect(find.byKey(const Key('shortfallWarning')), findsOneWidget);
    expect(find.byKey(const Key('extraPay')), findsNothing);
    expect(find.text('No extra this month: keep up the minimums first.'), findsOneWidget);
    // Minimums are still listed.
    expect(find.byKey(const Key('requiredPay_3_0')), findsOneWidget);
  });

  testWidgets('free users see the planner as Premium and keep basic reminders', (tester) async {
    await start(tester, premium: PremiumStoreArg.free);
    await open(tester, Routes.payoffPlanner);
    expect(find.byKey(const Key('plannerLocked')), findsOneWidget);
    router(tester).pop();
    await tester.pumpAndSettle();

    await open(tester, Routes.debtReminders);
    final weekly = tester.widget<SwitchListTile>(find.byKey(const Key('weeklySwitch')));
    expect(weekly.value, isFalse);
    await scrollAndTap(tester, find.byKey(const Key('settledSwitch')));
    final saved = DebtReminderSettings.fromJson(
      (await db.query('settings', where: 'key = ?', whereArgs: ['debt_reminders_v1'])).single['value']
          as String?,
    );
    expect(saved.settled, isFalse);
    // Due-date reminders stay free.
    await bumpData(tester);
    expect(reminders.scheduled.where((r) => r.id >= DebtReminderPlanner.idBase), isNotEmpty);
    expect(reminders.scheduled.where((r) => r.id == DebtReminderPlanner.weeklyId), isEmpty);
  });

  testWidgets('reminder settings change what is scheduled', (tester) async {
    await start(tester);
    await open(tester, Routes.debtReminders);
    await tester.tap(find.byKey(const Key('daysBefore_7')));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.byKey(const Key('salarySwitch')));
    await scrollAndTap(tester, find.byKey(const Key('weeklySwitch')), delta: -200);

    final raw = (await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['debt_reminders_v1'],
    )).single['value'];
    final json = jsonDecode(raw! as String) as Map<String, Object?>;
    expect(json['daysBefore'], [1, 3, 7]);
    expect(json['salaryDay'], 25);
    expect(json['weeklySummary'], isTrue);

    await bumpData(tester);
    final ids = reminders.scheduled.map((r) => r.id).toSet();
    expect(ids, contains(DebtReminderPlanner.salaryId));
    expect(ids, contains(DebtReminderPlanner.weeklyId));
    // Never an amount in the text.
    for (final r in reminders.scheduled) {
      expect('${r.title} ${r.body}', isNot(contains('RM')));
    }
  });
}

enum PremiumStoreArg { premium, free }

Future<List<PlanDebt>> _planDebts(Database db) async {
  final statuses = await DebtRepository(db).statuses(demoNow);
  return [
    for (final s in statuses)
      if (!s.debt.isLent && s.isOpen) ?PlanDebt.fromStatus(s),
  ];
}
