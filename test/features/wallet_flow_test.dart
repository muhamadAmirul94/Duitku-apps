import 'package:duitku/features/budgets/data/budget_repository.dart';
import 'package:duitku/features/budgets/domain/budget.dart';
import 'package:duitku/features/transactions/data/transaction_repository.dart';
import 'package:duitku/features/transactions/domain/money_transaction.dart';
import 'package:duitku/features/transactions/domain/transaction_type.dart';
import 'package:duitku/features/wallets/data/transfer_repository.dart';
import 'package:duitku/features/wallets/data/wallet_repository.dart';
import 'package:duitku/features/wallets/domain/transfer.dart';
import 'package:duitku/features/wallets/domain/wallet.dart';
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
    await db.insert('profile', {
      'id': 1,
      'name': 'Aisyah',
      'avatar_color': 0xFF10B981,
      'created_at': 0,
      'updated_at': 0,
    });
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester) async {
    await pumpApp(tester, db);
    await passSplash(tester);
  }

  Future<int> addBank(String name, int opening) => WalletRepository(db).create(
    WalletDraft(kind: WalletKind.bank, name: name, colorValue: 0xFF3B82F6, openingBalanceSen: opening),
  );

  Future<void> openWallets(WidgetTester tester) async {
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wallets'));
    await tester.pumpAndSettle();
  }

  testWidgets('creates a bank wallet with a starting balance from Settings', (tester) async {
    await start(tester);
    await openWallets(tester);
    expect(find.text('Cash'), findsOneWidget);

    await tester.tap(find.byTooltip('New wallet'));
    await tester.pumpAndSettle();
    // A name is required.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a name'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('walletNameField')), 'Maybank');
    await tester.enterText(find.byKey(const Key('openingBalanceField')), '1500.50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Wallet saved'), findsOneWidget);
    expect(find.text('Maybank'), findsOneWidget);
    expect(find.text('RM 1,500.50'), findsWidgets);
    final row = (await db.query('wallets', where: "name = 'Maybank'")).single;
    expect(row['kind'], 'bank');
    expect(row['opening_balance_sen'], 150050);
  });

  testWidgets('a credit card starts as money owed', (tester) async {
    await start(tester);
    await openWallets(tester);
    await tester.tap(find.byTooltip('New wallet'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('walletNameField')), 'Visa');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Credit card'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('openingBalanceField')), '800');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final row = (await db.query('wallets', where: "name = 'Visa'")).single;
    expect(row['kind'], 'credit_card');
    expect(row['opening_balance_sen'], -80000);
    expect(find.text('-RM 800.00'), findsWidgets);
  });

  testWidgets('transfer between wallets updates balances but not income or budgets', (tester) async {
    final maybank = await addBank('Maybank', 100000);
    await BudgetRepository(db).create(
      const BudgetDraft(categoryId: null, amountSen: 50000, rollover: false),
      startMonth: (year: DateTime.now().year, month: DateTime.now().month),
    );
    await start(tester);

    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.text('New transfer'), findsOneWidget);

    // Wallets must be chosen.
    await tester.enterText(find.byKey(const Key('transferAmountField')), '200');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Choose two different wallets'), findsOneWidget);

    Future<void> pick(String side, String wallet) async {
      final chip = find.descendant(
        of: find.byKey(Key(side)),
        matching: find.widgetWithText(ChoiceChip, wallet),
      );
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    await pick('transferFrom', 'Maybank');
    await pick('transferTo', 'Cash');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Transfer saved'), findsOneWidget);

    final transfer = (await db.query('transfers')).single;
    expect(transfer['from_wallet_id'], maybank);
    expect(transfer['to_wallet_id'], kCashWalletId);
    expect(transfer['amount_sen'], 20000);
    expect(await db.query('transactions'), isEmpty);

    // Dashboard: total unchanged, wallet balances moved, no income or spending.
    expect(find.text('RM 1,000.00'), findsWidgets);
    expect(find.text('RM 800.00'), findsOneWidget);
    expect(find.text('RM 200.00'), findsOneWidget);
    final status = (await BudgetRepository(
      db,
    ).statuses((year: DateTime.now().year, month: DateTime.now().month))).single;
    expect(status.spentSen, 0);

    // The transfer is listed, and can be filtered by wallet.
    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Maybank → Cash'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Maybank'));
    await tester.pumpAndSettle();
    expect(find.text('-RM 200.00'), findsWidgets);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Cash'));
    await tester.pumpAndSettle();
    expect(find.text('+RM 200.00'), findsWidgets);
  });

  testWidgets('edits and deletes a transfer from the list', (tester) async {
    final maybank = await addBank('Maybank', 0);
    await TransferRepository(db).insert(
      TransferDraft(
        fromWalletId: kCashWalletId,
        toWalletId: maybank,
        amountSen: 5000,
        occurredAt: DateTime.now(),
      ),
    );
    await start(tester);
    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash → Maybank'));
    await tester.pumpAndSettle();
    expect(find.text('Edit transfer'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('transferAmountField')), '75');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await db.query('transfers')).single['amount_sen'], 7500);

    await tester.tap(find.text('Cash → Maybank'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Transfer deleted'), findsOneWidget);
    expect(await db.query('transfers'), isEmpty);
  });

  testWidgets('transfer needs a second wallet', (tester) async {
    await start(tester);
    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.text('Add a second wallet to move money between wallets.'), findsOneWidget);
    await tester.tap(find.text('Add wallet'));
    await tester.pumpAndSettle();
    expect(find.text('New wallet'), findsOneWidget);
  });

  testWidgets('records an expense in a chosen wallet', (tester) async {
    final maybank = await addBank('Maybank', 0);
    await start(tester);
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amountField')), '9.90');
    await tester.tap(find.text('Food & drinks'));
    final chip = find.widgetWithText(ChoiceChip, 'Maybank');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final row = (await db.query('transactions')).single;
    expect(row['wallet_id'], maybank);
    expect(row['amount_sen'], 990);
  });

  testWidgets('the last active wallet cannot be archived; a used wallet cannot be deleted', (tester) async {
    final maybank = await addBank('Maybank', 0);
    await TransactionRepository(db).insert(
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: 100,
        categoryId: (await db.query('categories', where: "system_key = 'food'")).first['id']! as int,
        walletId: maybank,
        occurredAt: DateTime.now(),
      ),
    );
    await start(tester);
    await openWallets(tester);

    await tester.tap(find.text('Maybank'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Used by 1 record. Archive it instead.'), findsOneWidget);

    // Archive Maybank, then try to archive Cash, the only active wallet left.
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Wallet archived'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);

    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Keep at least one active wallet.'), findsOneWidget);
    expect((await db.query('wallets', where: 'id = ?', whereArgs: [kCashWalletId])).single['is_archived'], 0);
  });

  testWidgets('delete all data removes wallets and transfers and restores Cash', (tester) async {
    final maybank = await addBank('Maybank', 5000);
    await db.update('wallets', {'name': 'Duit poket', 'opening_balance_sen': 300}, where: 'id = 1');
    await TransferRepository(db).insert(
      TransferDraft(
        fromWalletId: maybank,
        toWalletId: kCashWalletId,
        amountSen: 100,
        occurredAt: DateTime.now(),
      ),
    );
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

    expect(await db.query('transfers'), isEmpty);
    final remaining = (await db.query('wallets')).single;
    expect(remaining['id'], kCashWalletId);
    expect(remaining['name'], isNull);
    expect(remaining['opening_balance_sen'], 0);
  });

  testWidgets('wallet screens are translated to Bahasa Melayu', (tester) async {
    await db.update('settings', {'value': 'ms'}, where: "key = 'language'");
    await addBank('Maybank', 0);
    await start(tester);
    expect(find.text('Dompet'), findsWidgets);
    expect(find.text('Tunai'), findsWidgets);
    await tester.tap(find.text('Pindah'));
    await tester.pumpAndSettle();
    expect(find.text('Pindahan baharu'), findsOneWidget);
    expect(find.text('Dari'), findsOneWidget);
  });
}
