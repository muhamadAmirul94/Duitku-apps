import 'package:duitku/features/budgets/data/budget_repository.dart';
import 'package:duitku/features/budgets/domain/budget.dart';
import 'package:duitku/features/transactions/data/transaction_repository.dart';
import 'package:duitku/features/transactions/domain/money_transaction.dart';
import 'package:duitku/features/transactions/domain/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  final now = DateTime.now();
  final thisMonth = (year: now.year, month: now.month);

  setUp(() async {
    db = await openTestDatabase();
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

  Future<void> start(WidgetTester tester) async {
    await pumpApp(tester, db);
    await passSplash(tester);
  }

  testWidgets('creates an overall budget from the Budget tab', (tester) async {
    await start(tester);
    // Dashboard invites the user to set a budget.
    await scrollTo(tester, find.text('Set a monthly budget'));
    expect(find.text('Set a monthly budget'), findsOneWidget);

    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.text('No budgets yet'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add budget'));
    await tester.pumpAndSettle();
    expect(find.text('New budget'), findsOneWidget);

    // Target and amount are required.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a category', skipOffstage: false), findsOneWidget);
    expect(find.text('Enter a valid amount greater than RM 0.00'), findsOneWidget);

    await tester.tap(find.text('All expenses'));
    await tester.enterText(find.byKey(const Key('budgetAmountField')), '2000');
    await tester.tap(find.text('Carry over to next month'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Budget saved'), findsOneWidget);
    expect(find.text('Monthly budget'), findsOneWidget);
    expect(find.text('RM 2,000.00 left'), findsOneWidget);

    final row = (await db.query('budgets')).single;
    expect(row['category_id'], isNull);
    expect(row['amount_sen'], 200000);
    expect(row['rollover'], 1);
    expect(row['start_month'], thisMonth.year * 100 + thisMonth.month);
  });

  testWidgets('warns when an expense pushes a budget past 80% and over', (tester) async {
    final food = await categoryId('food');
    await BudgetRepository(db)
        .create(BudgetDraft(categoryId: food, amountSen: 10000, rollover: false), startMonth: thisMonth);
    await start(tester);

    Future<void> addFood(String amount) async {
      await scrollAndTap(tester, find.text('Add expense'), delta: -200);
      await tester.enterText(find.byKey(const Key('amountField')), amount);
      await tester.tap(find.text('Food & drinks'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    await addFood('85');
    expect(find.text('Food & drinks: 85% of budget used'), findsOneWidget);
    // Dashboard budget card shows the category near its limit.
    await scrollTo(tester, find.text('Budget this month'));
    expect(find.text('Budget this month'), findsOneWidget);
    expect(find.text('Almost at limit'), findsOneWidget);

    await addFood('20.50');
    expect(find.text('Food & drinks: over budget by RM 5.50'), findsOneWidget);
    expect(find.text('Over budget'), findsOneWidget);
  });

  testWidgets('edits and deletes a budget', (tester) async {
    await BudgetRepository(
      db,
    ).create(const BudgetDraft(categoryId: null, amountSen: 50000, rollover: false), startMonth: thisMonth);
    await start(tester);
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Monthly budget'));
    await tester.pumpAndSettle();
    expect(find.text('Edit budget'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('budgetAmountField')), '750');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('RM 750.00 left'), findsOneWidget);
    expect((await db.query('budgets')).single['amount_sen'], 75000);

    await tester.tap(find.text('Monthly budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Budget deleted'), findsOneWidget);
    expect(find.text('No budgets yet'), findsOneWidget);
    expect(await db.query('budgets'), isEmpty);
  });

  testWidgets('custom category is created and usable, archived ones are hidden', (tester) async {
    await start(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Categories'));
    expect(find.text('Food & drinks'), findsOneWidget);

    await tester.tap(find.byTooltip('New category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Kopi');
    await tester.tap(find.byIcon(Icons.local_cafe_rounded));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Category saved'), findsOneWidget);
    expect(find.text('Kopi', skipOffstage: false), findsOneWidget);

    final row = (await db.query('categories', where: "name = 'Kopi'")).single;
    expect(row['type'], 'expense');
    expect(row['icon'], 'coffee');

    // Archive "Transport" from its edit screen.
    await tester.tap(find.text('Transport'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Category archived'), findsOneWidget);
    expect(find.text('Restore', skipOffstage: false), findsOneWidget);

    // The transaction form offers the new category but not the archived one.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    expect(find.text('Kopi', skipOffstage: false), findsOneWidget);
    expect(find.text('Transport', skipOffstage: false), findsNothing);

    await tester.enterText(find.byKey(const Key('amountField')), '6.50');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Kopi'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await db.query('transactions')).single['category_id'], row['id']);
  });

  testWidgets('category in use cannot be deleted', (tester) async {
    final id = await db.insert('categories', {
      'type': 'expense',
      'name': 'Kopi',
      'icon': 'coffee',
      'color': 0xFF78716C,
      'sort_order': 99,
    });
    await TransactionRepository(db).insert(
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: 650,
        categoryId: id,
        walletId: kCashWalletId,
        occurredAt: DateTime.now(),
      ),
    );
    await start(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Categories'));
    await tester.dragUntilVisible(find.text('Kopi'), find.byType(ReorderableListView), const Offset(0, -200));
    await tester.tap(find.text('Kopi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Used by 1 transaction or bill. Archive it instead.'), findsOneWidget);
    expect(await db.query('categories', where: 'id = ?', whereArgs: [id]), hasLength(1));
  });

  testWidgets('delete all data also clears budgets and restores categories', (tester) async {
    final food = await categoryId('food');
    await db.update('categories', {'name': 'Makan', 'is_archived': 1}, where: 'id = ?', whereArgs: [food]);
    await db.insert('categories', {'type': 'expense', 'name': 'Kopi', 'icon': 'coffee', 'color': 0});
    await BudgetRepository(db)
        .create(const BudgetDraft(categoryId: null, amountSen: 1000, rollover: false), startMonth: thisMonth);
    await start(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(find.text('Delete all data'), find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete everything'));
    await tester.pump();
    await passSplash(tester);

    expect(await db.query('budgets'), isEmpty);
    expect(await db.query('categories', where: 'system_key IS NULL'), isEmpty);
    final restored = (await db.query('categories', where: 'id = ?', whereArgs: [food])).single;
    expect(restored['name'], isNull);
    expect(restored['is_archived'], 0);
  });
}
