import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/app/routes.dart';
import 'package:mybudgetly/core/utils/date_utils.dart';
import 'package:mybudgetly/features/debts/data/debt_repository.dart';
import 'package:mybudgetly/features/debts/domain/debt.dart';
import 'package:mybudgetly/features/networth/data/asset_repository.dart';
import 'package:mybudgetly/features/networth/domain/asset.dart';
import 'package:mybudgetly/features/savings/data/savings_account_repository.dart';
import 'package:mybudgetly/features/savings/domain/savings_account.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:mybudgetly/features/zakat/data/zakat_repository.dart';
import 'package:mybudgetly/features/zakat/domain/zakat.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  final now = DateTime(2026, 12, 19, 10);

  group('ZakatEngine', () {
    test('2.5% rounded up to the sen, only at or above the nisab', () {
      expect(ZakatEngine.rate(0), 0);
      expect(ZakatEngine.rate(100000000), 2500000);
      // 10,000.01 x 2.5% = 250.00025: rounded up to 250.01.
      expect(ZakatEngine.rate(1000001), 25001);
      const src = ZakatSources(walletsSen: 3000000);
      expect(ZakatEngine.calculate(src, const ZakatSettings()).dueSen, 0, reason: 'no nisab yet');
      expect(ZakatEngine.calculate(src, const ZakatSettings()).hasNisab, isFalse);
      final at = ZakatEngine.calculate(src, const ZakatSettings(nisabSen: 3000000));
      expect(at.meetsNisab, isTrue);
      expect(at.dueSen, 75000);
      final below = ZakatEngine.calculate(src, const ZakatSettings(nisabSen: 3000001));
      expect(below.meetsNisab, isFalse);
      expect(below.dueSen, 0);
    });

    test('nisab from the gold price uses 85 g; a typed nisab wins', () {
      expect(ZakatEngine.nisab(const ZakatSettings(goldPricePerGramSen: 30000)), 2550000);
      expect(ZakatEngine.nisab(const ZakatSettings(goldPricePerGramSen: 30000, nisabSen: 2000000)), 2000000);
      expect(ZakatEngine.nisab(const ZakatSettings()), isNull);
    });

    test('only included lines count; typed lines always count; deductions never go below zero', () {
      const src = ZakatSources(
        walletsSen: 100,
        savingsAccountsSen: 200,
        goldSen: 400,
        investmentsSen: 800,
        owedToYouSen: 1600,
      );
      expect(ZakatEngine.calculate(src, const ZakatSettings()).wealthSen, 100 + 400);
      const all = ZakatSettings(
        includeSavingsAccounts: true,
        includeInvestments: true,
        includeOwedToYou: true,
        businessSen: 3200,
        otherSen: 6400,
        deductSen: 1000,
      );
      expect(ZakatEngine.calculate(src, all).wealthSen, 100 + 200 + 400 + 800 + 1600 + 3200 + 6400 - 1000);
      expect(ZakatEngine.calculate(src, all.copyWith(deductSen: 999999)).wealthSen, 0);
    });

    test('settings survive JSON and bad JSON falls back to the defaults', () {
      const s = ZakatSettings(
        nisabSen: 2400000,
        haulDate: 20270315,
        remind: false,
        includeWallets: false,
        includeGold: false,
        includeOwedToYou: true,
        businessSen: 5000,
        deductSen: 700,
      );
      expect(ZakatSettings.fromJson(s.toJson()), s);
      expect(ZakatSettings.fromJson('not json'), const ZakatSettings());
      expect(ZakatSettings.fromJson('[1]'), const ZakatSettings());
      final odd = ZakatSettings.fromJson('{"nisab": -5, "haul": 99, "remind": "yes", "business": 1.5}');
      expect(odd, const ZakatSettings());
    });

    test('next zakat date is one lunar year (354 days) later', () {
      expect(ZakatEngine.nextHaul(DateTime(2026, 12, 26)), DateTime(2027, 12, 15));
    });

    test('reminders 7 days before and on the day, only in the future', () {
      final plan = ZakatReminderPlanner.plan(DateTime(2026, 12, 26), now);
      // 19 Dec 09:00 has passed at 10:00.
      expect(plan, [(ZakatReminderPlanner.onTheDayId, DateTime(2026, 12, 26, 9), 0)]);
      expect(ZakatReminderPlanner.plan(DateTime(2027, 1, 30), now), hasLength(2));
      expect(ZakatReminderPlanner.plan(DateTime(2026, 12, 19), now), isEmpty);
    });
  });

  group('ZakatRepository', () {
    late Database db;
    setUp(() async => db = await openTestDatabase());
    tearDown(() => db.close());

    Future<int> categoryId(String key) async =>
        (await db.query('categories', where: 'system_key = ?', whereArgs: [key])).first['id']! as int;

    test('sources: positive non-card wallets, savings, active gold and investments, money lent', () async {
      final wallets = WalletRepository(db);
      await wallets.create(
        const WalletDraft(
          kind: WalletKind.bank,
          name: 'Bank',
          colorValue: 0xFF000000,
          openingBalanceSen: 500000,
        ),
      );
      await wallets.create(
        const WalletDraft(
          kind: WalletKind.ewallet,
          name: 'Overdrawn',
          colorValue: 0xFF000000,
          openingBalanceSen: -9000,
        ),
      );
      await wallets.create(
        const WalletDraft(
          kind: WalletKind.creditCard,
          name: 'Card',
          colorValue: 0xFF000000,
          openingBalanceSen: -20000,
        ),
      );
      await SavingsAccountRepository(db)
          .create(SavingsAccountKind.epf, balanceSen: 4000000, recordedOn: 20261201);
      final assets = AssetRepository(db);
      await assets.create(AssetKind.gold, name: 'Coins', valueSen: 800000, recordedOn: 20261201);
      final sold = await assets.create(
        AssetKind.gold,
        name: 'Old ring',
        valueSen: 100000,
        recordedOn: 20260101,
      );
      await assets.close(sold, on: 20261101);
      await assets.create(AssetKind.investment, name: 'Unit trust', valueSen: 300000, recordedOn: 20261201);
      await assets.create(AssetKind.property, name: 'House', valueSen: 40000000, recordedOn: 20261201);
      await DebtRepository(db).create(
        DebtDraft(
          direction: DebtDirection.lent,
          kind: DebtKind.person,
          name: 'Aiman',
          plan: DebtPlan.flexible,
          categoryId: await categoryId('debt_in'),
          walletId: kCashWalletId,
          balanceSen: 50000,
        ),
      );
      final s = await ZakatRepository(db).sources(now);
      expect(s.walletsSen, 500000);
      expect(s.savingsAccountsSen, 4000000);
      expect(s.goldSen, 800000);
      expect(s.investmentsSen, 300000);
      expect(s.owedToYouSen, 50000);
    });

    test('a payment is an expense in the Zakat category and can move the zakat date', () async {
      final repo = ZakatRepository(db);
      await repo.saveSettings(const ZakatSettings(nisabSen: 1000, haulDate: 20261226));
      final id = await repo.pay(
        amountSen: 75000,
        walletId: kCashWalletId,
        at: DateTime(2026, 12, 26, 12),
        note: 'Zakat 2026',
        nextHaul: DateTime(2027, 12, 15),
      );
      final tx = (await db.query('transactions', where: 'id = ?', whereArgs: [id])).single;
      expect(tx['type'], 'expense');
      expect(tx['amount_sen'], 75000);
      expect(tx['category_id'], await categoryId('zakat'));
      final settings = await repo.settings();
      expect(settings.haulDate, 20271215);
      expect(settings.nisabSen, 1000, reason: 'other settings kept');
      final payments = await repo.payments();
      expect(payments.single.transactionId, id);
      expect(payments.single.note, 'Zakat 2026');

      await repo.pay(amountSen: 100, walletId: kCashWalletId, at: DateTime(2027, 1, 2, 12));
      expect((await repo.settings()).haulDate, 20271215, reason: 'date unchanged without nextHaul');
      expect((await repo.payments()).first.amountSen, 100);
    });
  });

  group('screens', () {
    late Database db;
    late FakeReminderScheduler reminders;
    late int bank;

    setUp(() async {
      db = await openTestDatabase();
      reminders = FakeReminderScheduler();
      await db.insert('settings', {'key': 'onboarding_complete', 'value': 'true'});
      await db.insert('settings', {'key': 'language', 'value': 'en'});
      await db.insert('profile', {
        'id': 1,
        'name': 'Aina',
        'avatar_color': 0xFF10B981,
        'created_at': 0,
        'updated_at': 0,
      });
      bank = await WalletRepository(db).create(
        const WalletDraft(
          kind: WalletKind.bank,
          name: 'Bank',
          colorValue: 0xFF0EA5E9,
          openingBalanceSen: 2000000,
        ),
      );
      await AssetRepository(db)
          .create(AssetKind.gold, name: 'Coins', valueSen: 1000000, recordedOn: 20261201);
    });
    tearDown(() => db.close());

    Future<void> islamic(bool on) => db.insert('settings', {
      'key': 'islamic_options',
      'value': '$on',
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    Future<void> start(WidgetTester tester) async {
      await pumpApp(tester, db, now: now, reminders: reminders);
      await passSplash(tester);
    }

    Future<void> push(WidgetTester tester, String route) async {
      unawaited(GoRouter.of(tester.element(find.byType(Scaffold).last)).push(route));
      await tester.pumpAndSettle();
    }

    String text(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

    testWidgets('off by default: no zakat card, tile, category or Islamic financing switch', (tester) async {
      await start(tester);
      expect(find.byKey(const Key('zakatCard'), skipOffstage: false), findsNothing);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('islamicOptionsSwitch')));
      expect(find.byKey(const Key('zakatTile')), findsNothing);
      await push(tester, Routes.newTransaction);
      expect(find.text('Zakat', skipOffstage: false), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await push(tester, Routes.newDebt());
      expect(find.byKey(const Key('debtIslamicSwitch'), skipOffstage: false), findsNothing);
      expect(reminders.scheduled.where((r) => r.route == Routes.zakat), isEmpty);
    });

    testWidgets('turn it on, set the nisab from the gold price, record zakat and move the date', (
      tester,
    ) async {
      await ZakatRepository(db).saveSettings(const ZakatSettings(haulDate: 20261226));
      await start(tester);
      // Turn the module on in Settings.
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('islamicOptionsSwitch')));
      await tester.tap(find.byKey(const Key('islamicOptionsSwitch')));
      await tester.pumpAndSettle();
      expect(await db.query('settings', where: "key = 'islamic_options'"), [
        {'key': 'islamic_options', 'value': 'true'},
      ]);
      // A reminder on the zakat date (7 days before has already passed), with no amount.
      await bumpData(tester);
      final zakatReminders = reminders.scheduled.where((r) => r.route == Routes.zakat).toList();
      expect(zakatReminders.map((r) => r.at), [DateTime(2026, 12, 26, 9)]);
      expect(zakatReminders.single.body, 'Your zakat date is in 7 days.'.replaceAll('in 7 days', 'today'));
      expect(zakatReminders.single.body, isNot(contains('RM')));

      await scrollAndTap(tester, find.byKey(const Key('zakatTile')));
      expect(text(tester, 'zakatWealth'), 'RM 30,000.00');
      expect(text(tester, 'zakatStatus'), 'Set the nisab to see whether zakat is due.');
      expect(find.text('In 7 days'), findsOneWidget);

      await tester.tap(find.byKey(const Key('zakatNisabTile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gold price'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('zakatGoldPriceField')), '300');
      await tester.pumpAndSettle();
      expect(text(tester, 'zakatNisabPreview'), 'Nisab: RM 25,500.00');
      await tester.tap(find.byKey(const Key('zakatNisabSave')));
      await tester.pumpAndSettle();
      expect(text(tester, 'zakatDueAmount'), 'RM 750.00');
      expect(text(tester, 'zakatStatus'), 'Your wealth reaches the nisab.');

      // Leaving wallets out drops the wealth below the nisab.
      await scrollTo(tester, find.byKey(const Key('zakatLine_wallets')));
      await tester.tap(find.byKey(const Key('zakatLine_wallets')));
      await tester.pumpAndSettle();
      expect((await ZakatRepository(db).settings()).includeWallets, isFalse);
      await scrollTo(tester, find.byKey(const Key('zakatSummary')), delta: -300);
      expect(text(tester, 'zakatDueAmount'), 'RM 0.00');
      expect(text(tester, 'zakatStatus'), 'Below the nisab: no zakat is due on these figures.');
      await scrollTo(tester, find.byKey(const Key('zakatLine_wallets')));
      await tester.tap(find.byKey(const Key('zakatLine_wallets')));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('zakatPayButton')), delta: -300);

      // Record the payment from the bank and move the zakat date on a lunar year.
      await tester.tap(find.byKey(const Key('zakatPayButton')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(find.byKey(const Key('zakatPayAmountField'))).controller!.text,
        '750',
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Bank'));
      await tester.pumpAndSettle();
      expect(find.text('Set the next zakat date to Dec 15, 2027'), findsOneWidget);
      await tester.tap(find.byKey(const Key('zakatPayConfirm')));
      await tester.pumpAndSettle();
      expect(find.text('Zakat payment recorded'), findsOneWidget);

      final zakatCategory = (await db.query('categories', where: "system_key = 'zakat'")).single['id'];
      final tx = (await db.query(
        'transactions',
        where: 'category_id = ?',
        whereArgs: [zakatCategory],
      )).single;
      expect(tx['amount_sen'], 75000);
      expect(tx['wallet_id'], bank);
      expect(tx['note'], 'Zakat 2026');
      expect((await ZakatRepository(db).settings()).haulDate, AppDates.dateKey(DateTime(2027, 12, 15)));
      // The payment came out of the bank, so the figures moved too.
      expect(text(tester, 'zakatWealth'), 'RM 29,250.00');
      await scrollTo(tester, find.byKey(Key('zakatPayment_${tx['id']}')));

      // Home shows the card while the module is on.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('zakatCard')));
      expect(find.text('Zakat (2.5%): RM 731.25'), findsOneWidget);
    });

    testWidgets('the Zakat category and Islamic financing appear once the module is on', (tester) async {
      await islamic(true);
      await start(tester);
      await push(tester, Routes.newTransaction);
      expect(find.text('Zakat', skipOffstage: false), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await push(tester, Routes.newDebt());
      await tester.enterText(find.byKey(const Key('debtNameField')), 'Home financing');
      await scrollTo(tester, find.byKey(const Key('debtIslamicSwitch')));
      await tester.tap(find.byKey(const Key('debtIslamicSwitch')));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('debtPrincipalField')));
      expect(find.text('Flat profit rate (% a year)'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('debtPrincipalField')), '35000');
      await scrollTo(tester, find.byKey(const Key('debtTermField')));
      await tester.enterText(find.byKey(const Key('debtRateField')), '3.3');
      await tester.enterText(find.byKey(const Key('debtTermField')), '84');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final debt = (await DebtRepository(db).statuses(now)).single.debt;
      expect(debt.isIslamic, isTrue);
      expect((await db.query('debts')).single['is_islamic'], 1);
      await scrollTo(tester, find.text('Profit rate'));
      expect(find.text('Interest'), findsNothing);
    });
  });
}
