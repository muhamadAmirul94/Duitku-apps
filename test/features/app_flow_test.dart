import 'package:mybudgetly/core/widgets/brand_mark.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  Future<void> seedProfile() async {
    await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
    await db.insert('settings', {'key': 'language', 'value': 'en'});
    await db.insert('profile', {
      'id': 1,
      'name': 'Nur Aisyah',
      'avatar_color': 0xFF10B981,
      'created_at': 0,
      'updated_at': 0,
    });
  }

  testWidgets('first run: splash -> onboarding -> profile setup -> home', (tester) async {
    await pumpApp(tester, db);
    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.text('by Owns Creative Studio'), findsOneWidget);

    await passSplash(tester);
    expect(find.text('Track every ringgit'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Private and offline'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text("Let's get to know you"), findsOneWidget);
    // Empty name is rejected.
    await scrollAndTap(tester, find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Nur Aisyah');
    await scrollAndTap(tester, find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nur'), findsWidgets);
    expect(find.text('Total balance'), findsOneWidget);
    expect(find.text('No transactions yet', skipOffstage: false), findsOneWidget);

    // Persisted to SQLite.
    final settings = await db.query('settings', where: "key = 'onboarding_complete'");
    expect(settings.single['value'], 'true');
    expect((await db.query('profile')).single['name'], 'Nur Aisyah');
  });

  testWidgets('onboarding language switch shows Bahasa Melayu', (tester) async {
    await pumpApp(tester, db);
    await passSplash(tester);
    await tester.tap(find.text('BM'));
    await tester.pumpAndSettle();
    expect(find.text('Jejak setiap ringgit'), findsOneWidget);
    expect(find.text('Seterusnya'), findsOneWidget);
  });

  testWidgets('Malay device defaults to Bahasa Melayu', (tester) async {
    await pumpApp(tester, db, deviceLocale: const Locale('ms', 'MY'));
    await passSplash(tester);
    expect(find.text('Jejak setiap ringgit'), findsOneWidget);
  });

  testWidgets('returning user goes straight to the dashboard', (tester) async {
    await seedProfile();
    await pumpApp(tester, db);
    await passSplash(tester);
    expect(find.text('Total balance'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    // The add button lives on the Transactions tab, not over the dashboard charts.
    expect(find.byTooltip('Add transaction'), findsNothing);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add transaction'), findsOneWidget);
  });

  testWidgets('records an expense and updates the dashboard', (tester) async {
    await seedProfile();
    await pumpApp(tester, db);
    await passSplash(tester);

    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    expect(find.text('New transaction'), findsOneWidget);

    // Missing amount and category are reported.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an amount greater than zero'), findsOneWidget);
    expect(find.text('Choose a category', skipOffstage: false), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amountField')), '12.50');
    await tester.tap(find.text('Food & drinks'));
    final note = find.widgetWithText(TextFormField, 'Note (optional)');
    await tester.dragUntilVisible(note, find.byType(ListView), const Offset(0, -200));
    await tester.enterText(note, 'Nasi lemak');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction saved'), findsOneWidget);
    expect(find.text('-RM 12.50'), findsWidgets);
    await tester.dragUntilVisible(
      find.text('Spending, last 7 days'),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    expect(find.text('Spending, last 7 days'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Spending by category'),
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    expect(find.text('Spending by category'), findsOneWidget);
    // The expense came out of the built-in Cash wallet.
    expect((await db.query('transactions')).single['wallet_id'], kCashWalletId);

    final rows = await db.query('transactions');
    expect(rows.single['amount_sen'], 1250);
    expect(rows.single['type'], 'expense');
    expect(rows.single['note'], 'Nasi lemak');
  });

  testWidgets('save & add another keeps the form open for the next expense', (tester) async {
    await seedProfile();
    await pumpApp(tester, db);
    await passSplash(tester);

    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amountField')), '8.20');
    await tester.tap(find.text('Food & drinks'));
    await tester.tap(find.byKey(const Key('saveAndAddAnother')));
    await tester.pumpAndSettle();

    // Still on the form: the amount is empty and focused, the category is kept.
    expect(find.text('New transaction'), findsOneWidget);
    expect(find.text('Transaction saved'), findsOneWidget);
    final amount = tester.widget<EditableText>(
      find.descendant(of: find.byKey(const Key('amountField')), matching: find.byType(EditableText)),
    );
    expect(amount.controller.text, isEmpty);
    expect(amount.focusNode.hasFocus, isTrue);

    await tester.enterText(find.byKey(const Key('amountField')), '3.50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('New transaction'), findsNothing);

    final rows = await db.query('transactions', orderBy: 'id');
    expect(rows.map((r) => r['amount_sen']), [820, 350]);
    expect(rows.map((r) => r['category_id']).toSet(), hasLength(1));
  });

  testWidgets('edits and deletes a transaction from the list', (tester) async {
    await seedProfile();
    final repo = TransactionRepository(db);
    final salary = (await repo.categories(TransactionType.income)).first;
    await repo.insert(
      TransactionDraft(
        type: TransactionType.income,
        amountSen: 350000,
        categoryId: salary.id,
        walletId: kCashWalletId,
        occurredAt: DateTime.now(),
      ),
    );

    await pumpApp(tester, db);
    await passSplash(tester);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('+RM 3,500.00'), findsWidgets);

    await tester.tap(find.text('Salary'));
    await tester.pumpAndSettle();
    expect(find.text('Edit transaction'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amountField')), '3600');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('+RM 3,600.00'), findsWidgets);
    expect((await db.query('transactions')).single['amount_sen'], 360000);

    await tester.tap(find.text('Salary'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction deleted'), findsOneWidget);
    expect(find.text('No transactions in this month.'), findsOneWidget);
    expect(await db.query('transactions'), isEmpty);
  });

  testWidgets('settings change theme and language, and persist them', (tester) async {
    await seedProfile();
    await pumpApp(tester, db);
    await passSplash(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('Appearance'.toUpperCase()))).brightness, Brightness.dark);

    await tester.tap(find.text('Bahasa Melayu'));
    await tester.pumpAndSettle();
    expect(find.text('Tetapan'), findsWidgets);

    final rows = {for (final r in await db.query('settings')) r['key']: r['value']};
    expect(rows['theme_mode'], 'dark');
    expect(rows['language'], 'ms');
  });

  testWidgets('delete all data wipes the device and restarts onboarding', (tester) async {
    await seedProfile();
    final repo = TransactionRepository(db);
    final food = (await repo.categories(TransactionType.expense)).first;
    await repo.insert(
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: 500,
        categoryId: food.id,
        walletId: kCashWalletId,
        occurredAt: DateTime.now(),
      ),
    );

    await pumpApp(tester, db);
    await passSplash(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(find.text('Delete all data'), find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete everything'));
    await tester.pump();
    await passSplash(tester);

    expect(find.text('Track every ringgit'), findsOneWidget);
    expect(await db.query('transactions'), isEmpty);
    expect(await db.query('profile'), isEmpty);
    expect(await db.query('categories'), isNotEmpty);
  });
}
