import 'package:mybudgetly/features/bills/data/bill_repository.dart';
import 'package:mybudgetly/features/bills/domain/bill.dart';
import 'package:mybudgetly/features/bills/domain/recurrence.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudgetly/core/database/database_provider.dart';
import 'package:mybudgetly/features/bills/application/reminder_sync.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late FakeReminderScheduler reminders;
  final today = DateTime.now();
  DateTime day(int offset) => DateTime(today.year, today.month, today.day + offset);

  setUp(() async {
    db = await openTestDatabase();
    reminders = FakeReminderScheduler();
    await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
    await db.insert('settings', {'key': 'language', 'value': 'en'});
    await db.insert('profile', {
      'id': 1,
      'name': 'Aisyah',
      'avatar_color': 0xFF10B981,
      'created_at': 0,
      'updated_at': 0,
    });
  });
  tearDown(() => db.close());

  Future<int> categoryId(String key) async =>
      (await db.query('categories', where: 'system_key = ?', whereArgs: [key])).first['id']! as int;

  Future<int> addBill({
    String name = 'TNB',
    int sen = 15000,
    TransactionType type = TransactionType.expense,
    required DateTime due,
    int? remind = 1,
    bool active = true,
  }) async => BillRepository(db).create(
    BillDraft(
      type: type,
      name: name,
      amountSen: sen,
      categoryId: await categoryId(type == TransactionType.income ? 'salary' : 'bills'),
      walletId: kCashWalletId,
      frequency: Frequency.monthly,
      interval: 1,
      nextDue: due,
      remindDaysBefore: remind,
      isActive: active,
    ),
  );

  Future<void> start(WidgetTester tester) async {
    await pumpApp(tester, db, reminders: reminders);
    await passSplash(tester);
  }

  testWidgets('adds a bill from the dashboard and schedules its reminder', (tester) async {
    await start(tester);
    expect(reminders.scheduled, isEmpty);
    await scrollAndTap(tester, find.text('Track your bills'));
    expect(find.text('New bill'), findsOneWidget);

    // Name and amount are required.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a name'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('billNameField')), 'Unifi');
    await tester.enterText(find.byKey(const Key('billAmountField')), '129');
    // Every 2 months.
    await tester.tap(find.byTooltip('Less often'));
    await tester.pumpAndSettle();
    expect(find.text('Every 2 months'), findsOneWidget);
    await scrollAndTap(tester, find.widgetWithText(ChoiceChip, '3 days before'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsOneWidget);
    final row = (await db.query('bills')).single;
    expect(row['name'], 'Unifi');
    expect(row['amount_sen'], 12900);
    expect(row['interval_count'], 2);
    expect(row['remind_days'], 3);
    expect(row['category_id'], await categoryId('bills'));
    expect(row['wallet_id'], kCashWalletId);
    expect(reminders.permissionRequests, 1);
    // Due today after 9:00 gets no reminder; otherwise one is planned.
    if (today.hour < 9) {
      expect(reminders.scheduled.single.title, 'Unifi');
      expect(reminders.scheduled.single.body, startsWith('Due today'));
    }
    expect(find.text('Upcoming bills', skipOffstage: false), findsOneWidget);
  });

  testWidgets('pays an overdue bill from the dashboard', (tester) async {
    final id = await addBill(due: day(-2));
    await start(tester);
    await scrollTo(tester, find.text('2 days overdue'));
    expect(find.text('TNB'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Pay'));
    await tester.pumpAndSettle();
    expect(find.text('Record payment'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('payAmountField')), '162.45');
    await tester.tap(find.text('Mark as paid'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Payment recorded. Next due'), findsOneWidget);
    final tx = (await db.query('transactions')).single;
    expect(tx['amount_sen'], 16245);
    expect(tx['bill_id'], id);
    expect(tx['note'], 'TNB');
    expect((await db.query('bills')).single['next_index'], 1);
    // The dashboard balance includes the payment.
    await scrollTo(tester, find.text('Total balance'), delta: -200);
    expect(find.text('-RM 162.45'), findsWidgets);
  });

  testWidgets('skips an occurrence and receives recurring income on the Bills screen', (tester) async {
    await addBill(due: day(1));
    await addBill(name: 'Gaji', type: TransactionType.income, sen: 500000, due: day(0));
    await addBill(name: 'Insurance', due: day(40));
    await addBill(name: 'Gym', due: day(3), active: false);
    await start(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Bills & recurring'));

    expect(find.text('Overdue & due soon'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Due tomorrow'), findsOneWidget);
    expect(find.text('Expected today'), findsOneWidget);
    // Only the unpaid TNB bill (RM 150) is still to pay this month, if
    // tomorrow is still this month.
    if (day(1).month == today.month) {
      expect(find.text('RM 150.00'), findsWidgets);
    }

    await tester.tap(find.widgetWithText(FilledButton, 'Receive'));
    await tester.pumpAndSettle();
    expect(find.text('Record income'), findsOneWidget);
    await tester.tap(find.text('Mark as received'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Income recorded'), findsOneWidget);
    expect((await db.query('transactions')).single['type'], 'income');

    await tester.tap(find.widgetWithText(FilledButton, 'Pay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this time'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Skipped. Next due'), findsOneWidget);
    expect((await db.query('transactions')), hasLength(1));
    expect((await db.query('bills', where: "name = 'TNB'")).single['next_index'], 1);
  });

  testWidgets('a data change that moves no reminder does not reschedule alarms', (tester) async {
    await addBill(due: day(10), remind: 3);
    await start(tester);
    await tester.pump();
    expect(reminders.scheduled, hasLength(1));
    final calls = reminders.replaceCalls;
    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

    container.read(dataRevisionProvider.notifier).bump(); // e.g. an ordinary expense was saved
    await container.read(reminderSyncProvider.future);
    expect(reminders.replaceCalls, calls);

    await db.update('bills', {'remind_days': 1});
    container.read(dataRevisionProvider.notifier).bump();
    await container.read(reminderSyncProvider.future);
    expect(reminders.replaceCalls, calls + 1);
    expect(reminders.scheduled, hasLength(1));
  });

  testWidgets('edits, pauses and deletes a bill', (tester) async {
    final id = await addBill(due: day(10), remind: 3);
    await start(tester);
    await tester.pump();
    final scheduledBefore = reminders.scheduled.length;
    expect(scheduledBefore, 1);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Bills & recurring'));
    await tester.tap(find.text('TNB'));
    await tester.pumpAndSettle();
    expect(find.text('Edit bill'), findsOneWidget);
    await scrollTo(tester, find.text('No payments recorded yet.'));

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect((await db.query('bills')).single['is_active'], 0);
    expect(reminders.scheduled, isEmpty);

    await tester.tap(find.text('TNB'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Deleted'), findsOneWidget);
    expect(await db.query('bills', where: 'id = ?', whereArgs: [id]), isEmpty);
    expect(find.text('No bills yet'), findsOneWidget);
  });

  testWidgets('turning bill reminders off cancels them', (tester) async {
    await addBill(due: day(10), remind: 1);
    await start(tester);
    await tester.pump();
    expect(reminders.scheduled, hasLength(1));
    expect(reminders.scheduled.single.body, 'Due tomorrow. Open MyBudgetly to mark it as paid.');

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Bill reminders'));
    expect(reminders.scheduled, isEmpty);
    expect((await db.query('settings', where: "key = 'bill_reminders'")).single['value'], 'false');

    reminders.allow = false;
    await tester.tap(find.text('Bill reminders'));
    await tester.pumpAndSettle();
    expect(reminders.scheduled, hasLength(1));
    expect(find.textContaining('Notifications are off for MyBudgetly'), findsOneWidget);
  });

  testWidgets('delete all data removes bills and their reminders', (tester) async {
    await addBill(due: day(10), remind: 1);
    await start(tester);
    await tester.pump();
    expect(reminders.scheduled, hasLength(1));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Delete all data'));
    await tester.tap(find.text('Delete everything'));
    await tester.pump();
    await passSplash(tester);
    expect(await db.query('bills'), isEmpty);
    expect(reminders.scheduled, isEmpty);
  });

  testWidgets('bills are translated to Bahasa Melayu, reminders too', (tester) async {
    await db.update('settings', {'value': 'ms'}, where: "key = 'language'");
    await addBill(due: day(1), remind: 3);
    await start(tester);
    await scrollTo(tester, find.text('Bil akan datang'));
    expect(find.text('Perlu dibayar esok'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Bayar'), findsOneWidget);
    expect(reminders.scheduled.single.body, startsWith('Perlu dibayar'));
  });
}
