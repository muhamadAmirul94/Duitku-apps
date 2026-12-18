import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/debts/domain/payoff.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late FakeReminderScheduler reminders;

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
  tearDown(() {
    Money.currency = Currency.myr;
    return db.close();
  });

  Future<int> categoryId(String key) async =>
      (await db.query('categories', where: 'system_key = ?', whereArgs: [key])).first['id']! as int;

  Future<int> addDebt({
    String name = 'Abang',
    int sen = 100000,
    int? payment,
    int? dueDay,
    DebtDirection direction = DebtDirection.borrowed,
    DebtPlan plan = DebtPlan.flexible,
    DebtKind kind = DebtKind.person,
    int rateBp = 0,
  }) async => DebtRepository(db).create(
    DebtDraft(
      direction: direction,
      kind: kind,
      name: name,
      plan: plan,
      categoryId: await categoryId(direction == DebtDirection.borrowed ? 'debt_out' : 'debt_in'),
      walletId: kCashWalletId,
      balanceSen: sen,
      paymentSen: payment,
      dueDay: dueDay,
      rateBp: rateBp,
    ),
  );

  Future<DebtStatus> statusOf(int id) async => (await DebtRepository(db).statusById(id, DateTime.now()))!;

  Future<int> cashBalance() async =>
      (await WalletRepository(db).balances()).firstWhere((b) => b.wallet.id == kCashWalletId).balanceSen;

  Future<void> start(WidgetTester tester) async {
    await pumpApp(tester, db, reminders: reminders);
    await passSplash(tester);
  }

  Future<void> openDebts(WidgetTester tester) async {
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Debts & loans'));
  }

  testWidgets('adds a car loan, sees its instalment and records a payment', (tester) async {
    await start(tester);
    await openDebts(tester);
    expect(find.text('No debts tracked'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add debt'));
    await tester.pumpAndSettle();
    expect(find.text('New debt'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('debtNameField')), 'Proton Saga');
    await scrollTo(tester, find.byKey(const Key('debtPrincipalField')));
    await tester.enterText(find.byKey(const Key('debtPrincipalField')), '35000');
    await scrollTo(tester, find.byKey(const Key('debtPaidField')));
    await tester.enterText(find.byKey(const Key('debtRateField')), '3.3');
    await tester.enterText(find.byKey(const Key('debtTermField')), '84');
    await tester.enterText(find.byKey(const Key('debtPaidField')), '26');
    await tester.pumpAndSettle();
    // 35,000 + 35,000 x 3.3% x 7 = 43,085; / 84 = 512.92; 43,085 - 26 x 512.92 = 29,749.08.
    await scrollTo(tester, find.byKey(const Key('instalmentPreview')));
    expect(find.text('RM 512.92'), findsOneWidget);
    expect(find.text('RM 43,085.00'), findsOneWidget);
    expect(find.text('RM 29,749.08'), findsOneWidget);
    // Instalments already paid: the loan cannot be recorded as money received now.
    expect(find.byKey(const Key('recordLoanSwitch')), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // The new debt opens.
    expect(find.text('Proton Saga'), findsOneWidget);
    expect(find.byKey(const Key('debtOutstanding')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('debtOutstanding'))).data, 'RM 29,749.08');
    final debt = (await DebtRepository(db).statuses(DateTime.now())).single;
    expect(debt.debt.paymentSen, 51292);
    expect(await cashBalance(), 0);

    await tester.tap(find.byKey(const Key('recordDebtPaymentButton')));
    await tester.pumpAndSettle();
    expect(find.text('Record payment'), findsWidgets);
    await tester.tap(find.byKey(const Key('confirmDebtPayment')));
    await tester.pumpAndSettle();
    expect(find.text('Payment recorded. RM 29,236.16 left.'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('debtOutstanding'))).data, 'RM 29,236.16');
    expect((await statusOf(debt.debt.id)).outstandingSen, 2923616);
    expect(await cashBalance(), -51292);
  });

  testWidgets('interest rates keep their decimals in a currency without them', (tester) async {
    await db.insert('settings', {'key': 'currency', 'value': 'JPY'});
    final id = await addDebt(name: 'Car', plan: DebtPlan.reducing, sen: 100000000, rateBp: 350);
    await start(tester);
    await openDebts(tester);
    await tester.tap(find.text('Car'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3.5%'), findsWidgets);
    await tester.tap(find.byTooltip('Edit debt'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('debtRateField')));
    expect(tester.widget<TextFormField>(find.byKey(const Key('debtRateField'))).controller!.text, '3.5');
    await tester.enterText(find.byKey(const Key('debtRateField')), '4.25');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await statusOf(id)).debt.rateBp, 425);
  });

  testWidgets('money lent: records the loan, a repayment and settles it', (tester) async {
    await start(tester);
    await openDebts(tester);
    await tester.tap(find.text('Add money I lent'));
    await tester.pumpAndSettle();
    expect(find.text('Money I lent'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('debtNameField')), 'Aiman');
    await tester.enterText(find.byKey(const Key('debtBalanceField')), '200');
    // Recording the money lent is on by default.
    expect(tester.widget<SwitchListTile>(find.byKey(const Key('recordLoanSwitch'))).value, isTrue);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Still owed to you'), findsOneWidget);
    expect(await cashBalance(), -20000);

    await tester.tap(find.byKey(const Key('recordDebtPaymentButton')));
    await tester.pumpAndSettle();
    // More than is owed is refused.
    await tester.enterText(find.byKey(const Key('debtPayAmountField')), '250');
    await tester.tap(find.byKey(const Key('confirmDebtPayment')));
    await tester.pumpAndSettle();
    expect(find.text('More than the RM 200.00 still owed'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('debtPayAmountField')), '200');
    await tester.tap(find.byKey(const Key('confirmDebtPayment')));
    await tester.pumpAndSettle();
    expect(find.text('Fully repaid to you'), findsOneWidget);
    expect(find.text('Settled'), findsWidgets);
    expect(find.byKey(const Key('recordDebtPaymentButton')), findsNothing);
    expect(await cashBalance(), 0);

    await tester.pageBack();
    await tester.pumpAndSettle();
    // Listed under Settled.
    expect(find.text('Aiman'), findsOneWidget);
    expect(find.text('Settled'), findsWidgets);
  });

  testWidgets('adds a monthly reminder for a debt', (tester) async {
    final id = await addDebt(name: 'Abang', payment: 20000, dueDay: 28);
    await start(tester);
    await openDebts(tester);
    // Listed under "Due in the next 14 days" and "You owe".
    await tester.tap(find.text('Abang').last);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.byKey(const Key('addDebtReminder')));
    expect(find.text('Added to Bills & recurring'), findsOneWidget);
    expect(reminders.permissionRequests, 1);
    final bills = await db.query('bills', where: 'debt_id = ?', whereArgs: [id]);
    expect(bills.single['amount_sen'], 20000);
    expect(bills.single['remind_days'], 1);
    expect(find.text('In Bills & recurring'), findsOneWidget);
  });

  testWidgets('payoff planner shows the debt-free date and saves the plan', (tester) async {
    await addDebt(
      name: 'Kad',
      sen: 300000,
      payment: 15000,
      kind: DebtKind.other,
      plan: DebtPlan.reducing,
      rateBp: 1800,
    );
    await addDebt(name: 'Abang', sen: 50000, payment: 10000);
    await addDebt(name: 'Tiada bayaran', sen: 10000);
    await start(tester);
    await openDebts(tester);
    expect(find.byKey(const Key('debtFreeBy')), findsOneWidget);
    await tester.tap(find.text('Debt freedom planner'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('plannerDebtFree')));
    expect(find.byKey(const Key('plannerDebtFree')), findsOneWidget);

    await scrollTo(tester, find.byKey(const Key('plannerExtraField')), delta: -200);
    await tester.enterText(find.byKey(const Key('plannerExtraField')), '200');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Snowball'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('plannerSavings')));
    expect(find.byKey(const Key('plannerSavings')), findsOneWidget);
    await scrollTo(tester, find.textContaining('Not included'));
    expect(find.textContaining('Tiada bayaran'), findsOneWidget);
    await tester.tap(find.text('Save plan'));
    await tester.pumpAndSettle();
    expect(find.text('Plan saved'), findsOneWidget);
    expect(await DebtRepository(db).planSettings(), (PayoffStrategy.snowball, 20000));
  });

  testWidgets('updates the balance and deletes a debt', (tester) async {
    final id = await addDebt(name: 'Abang', sen: 100000);
    await start(tester);
    await openDebts(tester);
    await tester.tap(find.text('Abang'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update balance'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('debtNewBalanceField')), '850');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Balance updated'), findsOneWidget);
    expect((await statusOf(id)).outstandingSen, 85000);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this debt?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Deleted'), findsOneWidget);
    expect(find.text('No debts tracked'), findsOneWidget);
    expect(await db.query('debts'), isEmpty);
  });

  testWidgets('the dashboard shows what is owed', (tester) async {
    await addDebt(name: 'Abang', sen: 120000, payment: 20000);
    await addDebt(name: 'Aiman', sen: 5000, direction: DebtDirection.lent);
    await start(tester);
    await scrollTo(tester, find.byKey(const Key('debtSummaryCard')));
    final card = find.byKey(const Key('debtSummaryCard'));
    expect(find.descendant(of: card, matching: find.text('RM 1,200.00')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('RM 50.00')), findsOneWidget);
    expect(find.textContaining('Debt-free by'), findsOneWidget);
  });

  testWidgets('debts in Bahasa Melayu', (tester) async {
    await db.update('settings', {'value': 'ms'}, where: "key = 'language'");
    await addDebt(name: 'Abang', sen: 120000, payment: 20000, dueDay: 5);
    await start(tester);
    await tester.tap(find.text('Tetapan'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Hutang & pinjaman'));
    expect(find.text('Hutang anda'), findsWidgets);
    expect(find.text('RM 200.00 sebulan · setiap 5 hb'), findsOneWidget);
    await tester.tap(find.text('Abang'));
    await tester.pumpAndSettle();
    expect(find.text('Baki perlu dibayar'), findsOneWidget);
    expect(find.text('5 hb setiap bulan'), findsOneWidget);
  });

  testWidgets('delete all data removes debts and their reminder bills', (tester) async {
    final id = await addDebt(name: 'Abang', payment: 20000, dueDay: 28);
    await DebtRepository(db).createReminder(id, now: DateTime.now());
    await DebtRepository(db).pay(id, amountSen: 100, walletId: kCashWalletId, paidAt: DateTime.now());
    await DebtRepository(db).savePlanSettings(PayoffStrategy.snowball, 5000);
    await start(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Delete all data'));
    await tester.tap(find.text('Delete everything'));
    await tester.pump();
    await passSplash(tester);
    expect(await db.query('debts'), isEmpty);
    expect(await db.query('bills'), isEmpty);
    expect(await db.query('transactions'), isEmpty);
    expect(await DebtRepository(db).planSettings(), (PayoffStrategy.avalanche, 0));
    // The built-in debt categories are kept.
    expect(await db.query('categories', where: "system_key IN ('debt_out', 'debt_in')"), hasLength(2));
  });
}
