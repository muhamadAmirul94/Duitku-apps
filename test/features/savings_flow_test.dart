import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/savings/data/goal_repository.dart';
import 'package:mybudgetly/features/savings/data/savings_account_repository.dart';
import 'package:mybudgetly/features/savings/domain/goal.dart';
import 'package:mybudgetly/features/savings/domain/savings_account.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;

  setUp(() async {
    db = await openTestDatabase();
    await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
    await db.insert('settings', {'key': 'language', 'value': 'en'});
    // ASB, Tabung Haji and EPF are offered with the Malaysia template.
    await db.insert('settings', {'key': 'country', 'value': 'MY'});
    await db.insert('profile', {
      'id': 1,
      'name': 'Aisyah',
      'avatar_color': 0xFF10B981,
      'created_at': 0,
      'updated_at': 0,
    });
  });
  tearDown(() async {
    // The app currency is global; never let one test's choice leak into the next.
    Money.currency = Currency.myr;
    await db.close();
  });

  Future<int> balanceOf(int walletId) async =>
      (await WalletRepository(db).balances()).firstWhere((b) => b.wallet.id == walletId).balanceSen;

  Future<GoalStatus> goalStatus() async => (await GoalRepository(db).statuses(DateTime.now())).single;

  Future<void> start(WidgetTester tester) async {
    await pumpApp(tester, db);
    await passSplash(tester);
  }

  Future<void> openSavings(WidgetTester tester) async {
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Goals, ASB, Tabung Haji and EPF'));
  }

  testWidgets('creates a goal with a target date and adds money to it', (tester) async {
    await start(tester);
    await openSavings(tester);
    expect(find.text('Start saving for something'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'New goal'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('goalKind_hari_raya')));
    await tester.pumpAndSettle();
    // The name follows the kind until the user types one.
    expect(find.widgetWithText(TextFormField, 'Hari Raya'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('goalNameField')), 'Raya 2028');
    await tester.enterText(find.byKey(const Key('goalTargetField')), '3000');
    await tester.enterText(find.byKey(const Key('goalSavedField')), '500');
    await scrollTo(tester, find.byKey(const Key('goalDateSwitch')));
    await tester.tap(find.byKey(const Key('goalDateSwitch')));
    await tester.pumpAndSettle();
    // The picker opens a year ahead: 13 months including this one.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const Key('goalPreview')));
    // (3,000 - 500) / 13 = 192.307..., rounded up.
    expect(find.text('Save RM 192.31 a month for 13 months to get there.'), findsOneWidget);
    await scrollAndTap(tester, find.byKey(const Key('saveGoalButton')));

    // The new goal opens.
    expect(find.text('Raya 2028'), findsWidgets);
    expect(tester.widget<Text>(find.byKey(const Key('goalSaved'))).data, 'RM 500.00');
    var status = await goalStatus();
    expect(status.goal.kind, GoalKind.hariRaya);
    expect(status.targetSen, 300000);
    expect(status.monthsLeft, 13);
    expect(status.savedSen, 50000);

    await tester.tap(find.byKey(const Key('addToGoalButton')));
    await tester.pumpAndSettle();
    // No wallet chosen for the goal: nothing to move.
    expect(find.byKey(const Key('goalMoveSwitch')), findsNothing);
    expect(find.text('Only the goal changes; wallet balances stay the same.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('goalAmountField')), '250');
    await tester.tap(find.byKey(const Key('confirmGoalMoney')));
    await tester.pumpAndSettle();
    expect(find.text('Added to your goal'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('goalSaved'))).data, 'RM 750.00');
    status = await goalStatus();
    expect(status.savedSen, 75000);
    expect(await db.query('transfers'), isEmpty);
    expect(await balanceOf(kCashWalletId), 0);
  });

  testWidgets('moves money into the goal wallet, then takes some out', (tester) async {
    final bank = await WalletRepository(db).create(
      const WalletDraft(kind: WalletKind.bank, name: 'Tabung', colorValue: 0xFF3B82F6, openingBalanceSen: 0),
    );
    await GoalRepository(db).create(
      GoalDraft(kind: GoalKind.emergency, name: 'Emergency', targetSen: 600000, walletId: bank),
      now: DateTime.now(),
    );
    await start(tester);
    await openSavings(tester);
    await tester.tap(find.text('Emergency'));
    await tester.pumpAndSettle();
    expect(find.text('No target date'), findsOneWidget);

    await tester.tap(find.byKey(const Key('addToGoalButton')));
    await tester.pumpAndSettle();
    // Moving is on by default when the goal has a wallet; Cash is the other wallet.
    expect(tester.widget<SwitchListTile>(find.byKey(const Key('goalMoveSwitch'))).value, isTrue);
    expect(find.text('Also records a transfer from Cash to Tabung.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('goalAmountField')), '100');
    await tester.tap(find.byKey(const Key('confirmGoalMoney')));
    await tester.pumpAndSettle();
    expect(await balanceOf(bank), 10000);
    expect(await balanceOf(kCashWalletId), -10000);
    await scrollTo(tester, find.textContaining('From Cash'));

    await scrollTo(tester, find.byKey(const Key('withdrawFromGoalButton')), delta: -200);
    await tester.tap(find.byKey(const Key('withdrawFromGoalButton')));
    await tester.pumpAndSettle();
    // Suggests everything saved; more than that is refused.
    expect(find.widgetWithText(TextFormField, '100'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('goalAmountField')), '150');
    await tester.tap(find.byKey(const Key('confirmGoalMoney')));
    await tester.pumpAndSettle();
    expect(find.text('You can take out at most RM 100.00'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('goalAmountField')), '40');
    await tester.tap(find.byKey(const Key('goalMoveSwitch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmGoalMoney')));
    await tester.pumpAndSettle();
    expect(find.text('Taken out of your goal'), findsOneWidget);
    expect((await goalStatus()).savedSen, 6000);
    expect(await db.query('transfers'), hasLength(1), reason: 'the withdrawal was not moved');
    expect(await balanceOf(bank), 10000);
  });

  testWidgets('a reached goal can be marked done and moves to Completed', (tester) async {
    await GoalRepository(db).create(
      const GoalDraft(kind: GoalKind.gadget, name: 'New phone', targetSen: 250000),
      alreadySavedSen: 250000,
      now: DateTime.now(),
    );
    await start(tester);
    await openSavings(tester);
    expect(find.text('Goal reached'), findsOneWidget);
    await tester.tap(find.text('New phone'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('markGoalDoneButton')));
    await tester.pumpAndSettle();
    expect(find.text('Goal moved to Completed'), findsOneWidget);
    expect((await goalStatus()).goal.isArchived, isTrue);
    // Closed goals cannot take money until reopened.
    expect(find.byKey(const Key('addToGoalButton')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('No open goals. Start one for your next big plan.'), findsOneWidget);
  });

  testWidgets('deletes a goal', (tester) async {
    await GoalRepository(db).create(
      const GoalDraft(kind: GoalKind.travel, name: 'Bali', targetSen: 400000),
      alreadySavedSen: 1000,
      now: DateTime.now(),
    );
    await start(tester);
    await openSavings(tester);
    await tester.tap(find.text('Bali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goalMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmDeleteGoal')));
    await tester.pumpAndSettle();
    expect(find.text('Goal deleted'), findsOneWidget);
    expect(await db.query('goals'), isEmpty);
    expect(await db.query('goal_entries'), isEmpty);
  });

  testWidgets('tracks an ASB balance and updates it', (tester) async {
    await start(tester);
    await openSavings(tester);
    await tester.tap(find.text('Track ASB, Tabung Haji or EPF'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('accountBalanceField')), '10000');
    await scrollAndTap(tester, find.byKey(const Key('saveAccountButton')));
    expect(tester.widget<Text>(find.byKey(const Key('accountBalance'))).data, 'RM 10,000.00');

    await tester.tap(find.byKey(const Key('updateAccountBalanceButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('accountNewBalanceField')), '10500');
    await tester.tap(find.byKey(const Key('confirmAccountBalance')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('accountBalance'))).data, 'RM 10,500.00');
    final status = (await SavingsAccountRepository(db).statuses(DateTime.now())).single;
    expect(status.account.kind, SavingsAccountKind.asb);
    // Same day: the balance is replaced, not added.
    expect(status.records.map((r) => r.balanceSen), [1050000]);
    // Tracked balances never touch wallets.
    expect(await balanceOf(kCashWalletId), 0);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('longTermTotal'))).data, 'RM 10,500.00');
  });

  testWidgets('the dashboard shows goals and long-term savings, in Bahasa Melayu too', (tester) async {
    await db.update('settings', {'value': 'ms'}, where: "key = 'language'");
    await GoalRepository(db).create(
      const GoalDraft(kind: GoalKind.hajj, name: 'Umrah', targetSen: 1000000),
      alreadySavedSen: 250000,
      now: DateTime.now(),
    );
    await SavingsAccountRepository(db)
        .create(SavingsAccountKind.epf, balanceSen: 8000000, recordedOn: 20261201);
    await start(tester);
    await scrollTo(tester, find.byKey(const Key('savingsSummaryCard')));
    expect(find.text('Simpanan'), findsOneWidget);
    expect(find.text('Umrah'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('Simpanan jangka panjang'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('savingsSummaryCard')), matching: find.text('RM 80,000.00')),
      findsOneWidget,
    );
    await tester.tap(find.text('Umrah'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah wang'), findsOneWidget);
  });

  testWidgets('changing the currency relabels amounts without converting them', (tester) async {
    final salary = (await db.query('categories', where: "system_key = 'salary'")).single['id']! as int;
    await TransactionRepository(db).insert(
      TransactionDraft(
        type: TransactionType.income,
        amountSen: 125000,
        categoryId: salary,
        walletId: kCashWalletId,
        occurredAt: DateTime.now(),
      ),
    );
    await start(tester);
    expect(find.text('MYR'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.byKey(const Key('currencyTile')));
    await tester.enterText(find.byKey(const Key('currencySearchField')), 'yen');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('currency_USD')), findsNothing);
    await tester.tap(find.byKey(const Key('currency_JPY')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Amounts are not converted: RM 1,250.00 will show as ¥1,250.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('confirmCurrencyChange')));
    await tester.pumpAndSettle();
    expect(find.text('Amounts now show in JPY'), findsOneWidget);
    expect(find.text('Japanese Yen (¥)'), findsOneWidget);
    expect((await db.query('settings', where: "key = 'currency'")).single['value'], 'JPY');
    // Stored amounts are unchanged.
    expect((await db.query('transactions')).single['amount_sen'], 125000);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('JPY'), findsOneWidget);
    expect(find.text('¥1,250'), findsWidgets);
    expect(find.textContaining('RM'), findsNothing);
  });

  testWidgets('the currency can be chosen during first-run setup', (tester) async {
    await db.delete('profile');
    await start(tester);
    await scrollTo(tester, find.byKey(const Key('setupCurrencyTile')));
    expect(find.text('Malaysian Ringgit (RM)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('setupCurrencyTile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('currency_SGD')));
    await tester.pumpAndSettle();
    expect(find.text(r'Singapore Dollar (S$)'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Wei Ling');
    await scrollAndTap(tester, find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('SGD'), findsOneWidget);
    expect(find.text(r'S$0.00'), findsWidgets);
    expect((await db.query('settings', where: "key = 'currency'")).single['value'], 'SGD');
  });

  testWidgets('delete all data removes savings and restores ringgit', (tester) async {
    await db.insert('settings', {'key': 'currency', 'value': 'IDR'});
    final bank = await WalletRepository(db).create(
      const WalletDraft(kind: WalletKind.bank, name: 'Tabung', colorValue: 0xFF3B82F6, openingBalanceSen: 0),
    );
    final goal = await GoalRepository(db).create(
      GoalDraft(kind: GoalKind.house, name: 'Rumah', targetSen: 5000000, walletId: bank),
      now: DateTime.now(),
    );
    await GoalRepository(db).deposit(goal, amountSen: 10000, at: DateTime.now(), fromWalletId: kCashWalletId);
    await SavingsAccountRepository(db).create(SavingsAccountKind.asb, balanceSen: 100, recordedOn: 20261201);
    await start(tester);
    expect(find.text('IDR'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Delete all data'));
    await tester.tap(find.text('Delete everything'));
    await tester.pump();
    await passSplash(tester);
    for (final table in ['goals', 'goal_entries', 'savings_accounts', 'savings_balances', 'transfers']) {
      expect(await db.query(table), isEmpty, reason: table);
    }
    expect(Money.currency, Currency.myr);
  });
}
