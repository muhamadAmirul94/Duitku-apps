import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/networth/data/asset_repository.dart';
import 'package:mybudgetly/features/networth/data/net_worth_repository.dart';
import 'package:mybudgetly/features/networth/domain/asset.dart';
import 'package:mybudgetly/features/networth/domain/net_worth.dart';
import 'package:mybudgetly/features/savings/data/savings_account_repository.dart';
import 'package:mybudgetly/features/savings/domain/savings_account.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/transfer_repository.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/transfer.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  final now = DateTime(2026, 12, 16, 10);
  late Database db;
  late TransactionRepository txns;
  late AssetRepository assets;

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
    txns = TransactionRepository(db);
    assets = AssetRepository(db);
  });
  tearDown(() => db.close());

  Future<void> record(TransactionType type, int sen, DateTime at, {int wallet = kCashWalletId}) async {
    final category = (await txns.categories(type)).first;
    await txns.insert(
      TransactionDraft(type: type, amountSen: sen, categoryId: category.id, walletId: wallet, occurredAt: at),
    );
  }

  Future<int> debt(DebtDirection direction, int sen, DateTime added) async {
    final type = direction == DebtDirection.lent ? TransactionType.income : TransactionType.expense;
    final key = direction == DebtDirection.lent ? 'debt_in' : 'debt_out';
    final category = (await txns.categories(type)).firstWhere((c) => c.systemKey == key);
    final id = await DebtRepository(db).create(
      DebtDraft(
        direction: direction,
        kind: direction == DebtDirection.lent ? DebtKind.person : DebtKind.personal,
        name: direction == DebtDirection.lent ? 'Lent to Ali' : 'Loan',
        plan: DebtPlan.flexible,
        categoryId: category.id,
        walletId: kCashWalletId,
        balanceSen: sen,
      ),
    );
    await db.update(
      'debts',
      {'balance_at': added.millisecondsSinceEpoch, 'created_at': added.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    return id;
  }

  /// Wallets, a card, EPF, a house, a family loan, a debt being repaid and money lent.
  Future<int> seed() async {
    final card = await WalletRepository(db).create(
      const WalletDraft(
        kind: WalletKind.creditCard,
        name: 'Visa',
        colorValue: 0xFF3B82F6,
        openingBalanceSen: 0,
      ),
    );
    await record(TransactionType.income, 500000, DateTime(2026, 10, 1, 12));
    await record(TransactionType.expense, 100000, DateTime(2026, 11, 5));
    await record(TransactionType.expense, 30000, DateTime(2026, 11, 10), wallet: card);
    await TransferRepository(db).insert(
      TransferDraft(
        fromWalletId: kCashWalletId,
        toWalletId: card,
        amountSen: 10000,
        occurredAt: DateTime(2026, 12, 2),
      ),
    );
    final savings = SavingsAccountRepository(db);
    final epf = await savings.create(SavingsAccountKind.epf, balanceSen: 1000000, recordedOn: 20261015);
    await savings.recordBalance(epf, balanceSen: 1100000, recordedOn: 20261201);
    final house = await assets.create(
      AssetKind.property,
      name: 'House',
      valueSen: 20000000,
      recordedOn: 20260920,
    );
    await assets.recordValue(house, valueSen: 21000000, recordedOn: 20261201);
    await assets.create(AssetKind.otherLiability, name: 'Family loan', valueSen: 50000, recordedOn: 20261101);
    final loan = await debt(DebtDirection.borrowed, 200000, DateTime(2026, 10, 20));
    await DebtRepository(db)
        .pay(loan, amountSen: 50000, walletId: kCashWalletId, paidAt: DateTime(2026, 11, 25));
    await debt(DebtDirection.lent, 20000, DateTime(2026, 10, 20));
    return house;
  }

  Future<NetWorthInputs> inputs() => NetWorthRepository(db).inputs(now);

  test('net worth adds what is owned and takes away what is owed', () async {
    await seed();
    final n = NetWorthEngine.now(await inputs());
    expect(n.walletsSen, 340000); // 500,000 - 100,000 - 50,000 repaid - 10,000 to the card
    expect(n.creditCardsSen, 20000);
    expect(n.savingsSen, 1100000);
    expect(n.assetsSen, 21000000);
    expect(n.owedToYouSen, 20000);
    expect(n.debtsSen, 150000);
    expect(n.liabilitiesSen, 50000);
    expect(n.ownSen, 22460000);
    expect(n.oweSen, 220000);
    expect(n.netSen, 22240000);
    // The wallets and card match the balances shown everywhere else.
    expect(n.walletsSen - n.creditCardsSen, await WalletRepository(db).totalBalance());
  });

  test('history uses the balances and values recorded by each month end', () async {
    await seed();
    final i = await inputs();
    final last = NetWorthEngine.endOfLastMonth(i, now)!;
    expect(last.walletsSen, 350000);
    expect(last.creditCardsSen, 30000);
    expect(last.savingsSen, 1000000);
    expect(last.assetsSen, 20000000);
    expect(last.debtsSen, 150000);
    expect(last.netSen, 21140000);

    final history = NetWorthEngine.history(i, now);
    // Nothing was recorded before 20 September, so the history starts at its end.
    expect(history.map((p) => p.date), [
      DateTime(2026, 9, 30),
      DateTime(2026, 10, 31),
      DateTime(2026, 11, 30),
      DateTime(2026, 12, 16),
    ]);
    // 30 September: only the house; the debts were added in October.
    expect(history[0].value.netSen, 20000000);
    // 31 October: salary, EPF, the house, money lent, the whole loan.
    expect(history[1].value.netSen, 500000 + 1000000 + 20000000 + 20000 - 200000);
    expect(history[2].value.netSen, last.netSen);
    expect(history.last.value.netSen, 22240000);
  });

  test('a sold asset is 0 from that day and keeps its past', () async {
    final house = await seed();
    await assets.close(house, on: 20261216);
    final status = (await assets.statusById(house))!;
    expect(status.asset.isArchived, isTrue);
    expect(status.valueSen, 0);
    final i = await inputs();
    expect(NetWorthEngine.now(i).assetsSen, 0);
    expect(NetWorthEngine.endOfLastMonth(i, now)!.assetsSen, 20000000);
    await assets.reopen(house);
    expect((await assets.statusById(house))!.asset.isArchived, isFalse);
  });

  test('asset repository: same-day values replace, one value always kept, sides stay', () async {
    final id = await assets.create(
      AssetKind.gold,
      name: '  Coins ',
      note: ' ',
      valueSen: 100,
      recordedOn: 20261201,
    );
    var status = (await assets.statusById(id))!;
    expect(status.asset.name, 'Coins');
    expect(status.asset.note, isNull);
    await assets.recordValue(id, valueSen: 200, recordedOn: 20261201);
    await assets.recordValue(id, valueSen: 300, recordedOn: 20261210);
    status = (await assets.statusById(id))!;
    expect(status.records.map((r) => r.valueSen), [300, 200]);
    expect(status.changeSincePreviousSen, 100);
    await assets.deleteRecord(status.records.first.id);
    status = (await assets.statusById(id))!;
    expect(() => assets.deleteRecord(status.records.single.id), throwsStateError);
    expect(() => assets.update(id, AssetKind.loan, name: 'Coins'), throwsArgumentError);
    await assets.update(id, AssetKind.investment, name: 'Unit trust', note: 'Public Mutual');
    expect((await assets.statusById(id))!.asset.kind, AssetKind.investment);
    expect(
      () => assets.create(AssetKind.gold, name: ' ', valueSen: 1, recordedOn: 20261201),
      throwsArgumentError,
    );
    expect(() => assets.recordValue(id, valueSen: -1, recordedOn: 20261201), throwsArgumentError);
    await assets.delete(id);
    expect(await db.query('asset_values'), isEmpty);
  });

  test('a card debt is counted once, through its wallet', () async {
    final card = await WalletRepository(db).create(
      const WalletDraft(
        kind: WalletKind.creditCard,
        name: 'Visa',
        colorValue: 0xFF3B82F6,
        openingBalanceSen: 0,
      ),
    );
    await record(TransactionType.expense, 45000, DateTime(2026, 12, 3), wallet: card);
    final category = (await txns.categories(TransactionType.expense))
        .firstWhere((c) => c.systemKey == 'debt_out');
    await DebtRepository(db).create(
      DebtDraft(
        direction: DebtDirection.borrowed,
        kind: DebtKind.creditCard,
        name: 'Visa',
        plan: DebtPlan.reducing,
        categoryId: category.id,
        walletId: kCashWalletId,
        cardWalletId: card,
      ),
    );
    final n = NetWorthEngine.now(await inputs());
    expect(n.creditCardsSen, 45000);
    expect(n.debtsSen, 0);
    expect(n.netSen, -45000);
  });

  testWidgets('Home shows net worth; an asset is added, revalued and sold', (tester) async {
    await seed();
    await pumpApp(tester, db, now: now);
    await passSplash(tester);
    await scrollTo(tester, find.byKey(const Key('netWorthCard')));
    expect(tester.widget<Text>(find.byKey(const Key('homeNetWorth'))).data, Money.format(22240000));
    expect(
      find.text('${Money.format(1100000, showPlusSign: true)} since the end of last month'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('homeNetWorth')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('netWorthTotal'))).data, Money.format(22240000));
    await scrollAndTap(tester, find.text('Add asset'));
    await tester.tap(find.byKey(const Key('assetKind_vehicle')));
    await tester.enterText(find.byKey(const Key('assetNameField')), 'Myvi');
    await tester.enterText(find.byKey(const Key('assetValueField')), '30000');
    await scrollAndTap(tester, find.byKey(const Key('saveAssetButton')));
    await tester.pumpAndSettle();

    final row = (await db.query('assets', where: "name = 'Myvi'")).single;
    expect(row['kind'], 'vehicle');
    final id = row['id']! as int;
    expect(
      (await db.query('asset_values', where: 'asset_id = ?', whereArgs: [id])).single['value_sen'],
      3000000,
    );
    expect(tester.widget<Text>(find.byKey(const Key('assetValue'))).data, Money.format(3000000));

    await tester.tap(find.byKey(const Key('updateAssetValueButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('assetNewValueField')), '28500');
    await tester.tap(find.byKey(const Key('confirmAssetValue')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('assetValue'))).data, Money.format(2850000));

    await scrollAndTap(tester, find.byKey(const Key('closeAssetButton')));
    await tester.tap(find.byKey(const Key('confirmCloseAsset')));
    await tester.pumpAndSettle();
    expect((await db.query('assets', where: 'id = ?', whereArgs: [id])).single['is_archived'], 1);
    expect(tester.widget<Text>(find.byKey(const Key('assetValue'))).data, Money.format(0));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Sold or closed'));
    expect(find.text('Myvi'), findsOneWidget);
    await tester.fling(find.byType(ListView).last, const Offset(0, 3000), 3000);
    await tester.pumpAndSettle();
    // Sold today, so it no longer adds to net worth.
    expect(tester.widget<Text>(find.byKey(const Key('netWorthTotal'))).data, Money.format(22240000));
  });
}
