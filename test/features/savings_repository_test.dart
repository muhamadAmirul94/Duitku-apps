import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/savings/data/goal_repository.dart';
import 'package:mybudgetly/features/savings/data/savings_account_repository.dart';
import 'package:mybudgetly/features/savings/domain/goal.dart';
import 'package:mybudgetly/features/savings/domain/savings_account.dart';
import 'package:mybudgetly/features/wallets/data/transfer_repository.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/transfer.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  late Database db;
  late GoalRepository goals;
  late SavingsAccountRepository accounts;
  late int bank;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() async {
    db = await openTestDatabase();
    goals = GoalRepository(db);
    accounts = SavingsAccountRepository(db);
    bank = await WalletRepository(db).create(
      const WalletDraft(kind: WalletKind.bank, name: 'Tabung', colorValue: 0xFF000000, openingBalanceSen: 0),
    );
  });
  tearDown(() => db.close());

  Future<int> balanceOf(int walletId) async =>
      (await WalletRepository(db).balances()).firstWhere((b) => b.wallet.id == walletId).balanceSen;

  GoalDraft draft({int target = 300000, int? date = 20270630, int? wallet}) => GoalDraft(
    kind: GoalKind.hariRaya,
    name: '  Raya 2027 ',
    targetSen: target,
    targetDate: date,
    walletId: wallet,
  );

  Future<GoalStatus> statusOf(int id, [DateTime? at]) async => (await goals.statusById(id, at ?? now))!;

  group('GoalStatus maths', () {
    GoalStatus status({required int saved, int? before, int? date = 20270630, int target = 300000}) =>
        GoalStatus(
          goal: Goal(
            id: 1,
            kind: GoalKind.other,
            name: 'x',
            targetSen: target,
            targetDate: date,
            walletId: null,
            archivedAt: null,
            createdAt: now,
          ),
          savedSen: saved,
          savedBeforeMonthSen: before ?? saved,
          today: DateTime(2027, 3, 10),
        );

    test('months left count this month and the target month', () {
      expect(status(saved: 0).monthsLeft, 4); // Mar, Apr, May, Jun
      expect(status(saved: 0, date: 20270331).monthsLeft, 1);
      expect(status(saved: 0, date: 20270310).monthsLeft, 1);
      expect(status(saved: 0, date: null).monthsLeft, isNull);
    });

    test('monthly need is rounded up and measured from the start of the month', () {
      expect(status(saved: 0, target: 100001).monthlyNeedSen, 25001);
      final s = status(saved: 120000, before: 100000);
      expect(s.monthlyNeedSen, 50000); // (300000 - 100000) / 4
      expect(s.savedThisMonthSen, 20000);
      expect(s.leftThisMonthSen, 30000);
      expect(status(saved: 160000, before: 100000).leftThisMonthSen, 0);
    });

    test('rounds up to whole units for currencies without decimals', () {
      Money.currency = Currency.fromCode('IDR');
      addTearDown(() => Money.currency = Currency.myr);
      expect(status(saved: 0, target: 100100).monthlyNeedSen, 25100);
    });

    test('reached, overdue and percent', () {
      expect(status(saved: 300000).isReached, isTrue);
      expect(status(saved: 300000).monthlyNeedSen, isNull);
      expect(status(saved: 450000).percent, 100);
      expect(status(saved: 299999).percent, 99);
      expect(status(saved: 0, date: 20270309).isOverdue, isTrue);
      expect(status(saved: 0, date: 20270309).monthsLeft, isNull);
      expect(status(saved: 300000, date: 20270309).isOverdue, isFalse);
      // Never asks for more this month than what is left overall.
      expect(status(saved: 299000, before: 0, date: 20270331).leftThisMonthSen, 1000);
    });
  });

  group('goals', () {
    test('creates a goal with money already saved', () async {
      final id = await goals.create(draft(), alreadySavedSen: 50000, now: now);
      final s = await statusOf(id);
      expect(s.goal.name, 'Raya 2027');
      expect(s.savedSen, 50000);
      expect(s.savedThisMonthSen, 50000);
      expect(s.remainingSen, 250000);
      // Already-saved money is not a transfer.
      expect(await db.query('transfers'), isEmpty);
      // Next month it counts as saved before the month.
      expect((await statusOf(id, DateTime(2027, 4, 1))).savedBeforeMonthSen, 50000);
    });

    test('rejects invalid goals', () async {
      expect(() => goals.create(draft(target: 0), now: now), throwsArgumentError);
      expect(() => goals.create(draft(target: Money.maxSen + 1), now: now), throwsArgumentError);
      expect(() => goals.create(draft(wallet: 999), now: now), throwsArgumentError);
      expect(
        () => goals.create(
          const GoalDraft(kind: GoalKind.other, name: ' ', targetSen: 1),
          now: now,
        ),
        throwsArgumentError,
      );
    });

    test('deposit without a move changes no wallet', () async {
      final id = await goals.create(draft(wallet: bank), now: now);
      await goals.deposit(id, amountSen: 20000, at: now);
      expect((await statusOf(id)).savedSen, 20000);
      expect(await balanceOf(bank), 0);
      expect(await balanceOf(kCashWalletId), 0);
    });

    test('deposit moved from another wallet records a transfer into the goal wallet', () async {
      final id = await goals.create(draft(wallet: bank), now: now);
      await goals.deposit(id, amountSen: 20000, at: now, fromWalletId: kCashWalletId);
      expect(await balanceOf(bank), 20000);
      expect(await balanceOf(kCashWalletId), -20000);
      final transfer = (await db.query('transfers')).single;
      expect(transfer['note'], 'Raya 2027');
      final entry = (await goals.entries(id)).single;
      expect(entry.transferId, transfer['id']);
      expect(entry.otherWalletId, kCashWalletId);
      expect(entry.amountSen, 20000);
    });

    test('a moved entry follows edits to its transfer', () async {
      final id = await goals.create(draft(wallet: bank), now: now);
      await goals.deposit(id, amountSen: 20000, at: now, fromWalletId: kCashWalletId);
      final transferId = (await db.query('transfers')).single['id']! as int;
      await TransferRepository(db).update(
        transferId,
        TransferDraft(
          fromWalletId: kCashWalletId,
          toWalletId: bank,
          amountSen: 35000,
          occurredAt: DateTime(2027, 2, 1),
        ),
      );
      final s = await statusOf(id);
      expect(s.savedSen, 35000);
      expect(s.savedBeforeMonthSen, 35000, reason: 'the transfer date moved to February');
      // Deleting the transfer elsewhere removes it from the goal.
      await TransferRepository(db).delete(transferId);
      expect((await statusOf(id)).savedSen, 0);
    });

    test('moving money needs the goal to have a wallet', () async {
      final id = await goals.create(draft(), now: now);
      expect(
        () => goals.deposit(id, amountSen: 100, at: now, fromWalletId: kCashWalletId),
        throwsArgumentError,
      );
      expect(await db.query('goal_entries'), isEmpty, reason: 'rolled back');
    });

    test('withdraw takes out at most what is saved, optionally moving it', () async {
      final id = await goals.create(draft(wallet: bank), now: now);
      await goals.deposit(id, amountSen: 20000, at: now, fromWalletId: kCashWalletId);
      await expectLater(
        goals.withdraw(id, amountSen: 20001, at: now),
        throwsA(isA<GoalWithdrawalTooHighException>().having((e) => e.savedSen, 'savedSen', 20000)),
      );
      await goals.withdraw(id, amountSen: 5000, at: now, toWalletId: kCashWalletId);
      expect((await statusOf(id)).savedSen, 15000);
      expect(await balanceOf(bank), 15000);
      expect(await balanceOf(kCashWalletId), -15000);
      final entries = await goals.entries(id);
      expect(entries.first.amountSen, -5000);
      expect(entries.first.otherWalletId, kCashWalletId);
    });

    test('deleting an entry undoes its transfer, but never takes a goal below zero', () async {
      final id = await goals.create(draft(wallet: bank), now: now);
      final deposit = await goals.deposit(id, amountSen: 20000, at: now, fromWalletId: kCashWalletId);
      final withdrawal = await goals.withdraw(id, amountSen: 15000, at: now);
      await expectLater(goals.deleteEntry(deposit), throwsA(isA<GoalWithdrawalTooHighException>()));
      await goals.deleteEntry(withdrawal);
      await goals.deleteEntry(deposit);
      expect((await statusOf(id)).savedSen, 0);
      expect(await db.query('transfers'), isEmpty);
      expect(await balanceOf(kCashWalletId), 0);
    });

    test('archive, reopen and delete; transfers stay after a delete', () async {
      final id = await goals.create(draft(wallet: bank), now: now);
      await goals.deposit(id, amountSen: 20000, at: now, fromWalletId: kCashWalletId);
      await goals.setArchived(id, archived: true);
      expect((await statusOf(id)).goal.isArchived, isTrue);
      await goals.setArchived(id, archived: false);
      expect((await statusOf(id)).goal.isArchived, isFalse);
      await goals.delete(id);
      expect(await goals.statusById(id, now), isNull);
      expect(await db.query('goal_entries'), isEmpty);
      expect(await db.query('transfers'), hasLength(1));
      expect(await balanceOf(bank), 20000);
    });

    test('updates name, target, date and wallet', () async {
      final id = await goals.create(draft(), now: now);
      await goals.update(
        id,
        GoalDraft(kind: GoalKind.travel, name: 'Japan', targetSen: 800000, walletId: bank),
      );
      final g = (await goals.byId(id))!;
      expect(
        (g.kind, g.name, g.targetSen, g.targetDate, g.walletId),
        (GoalKind.travel, 'Japan', 800000, null, bank),
      );
    });
  });

  group('savings accounts', () {
    test('tracks balances over time; one record per day', () async {
      final id = await accounts.create(SavingsAccountKind.asb, balanceSen: 1000000, recordedOn: 20261215);
      await accounts.recordBalance(id, balanceSen: 1060000, recordedOn: 20270301);
      await accounts.recordBalance(id, balanceSen: 1065000, recordedOn: 20270301);
      final s = (await accounts.statusById(id, now))!;
      expect(s.records.map((r) => r.balanceSen), [1065000, 1000000]);
      expect(s.balanceSen, 1065000);
      expect(s.changeSincePreviousSen, 65000);
      expect(s.changeThisYearSen, 65000);
      expect(s.account.name, isNull);
    });

    test('no change this year without an older record', () async {
      final id = await accounts.create(SavingsAccountKind.epf, balanceSen: 500000, recordedOn: 20270101);
      await accounts.recordBalance(id, balanceSen: 520000, recordedOn: 20270201);
      final s = (await accounts.statusById(id, now))!;
      expect(s.changeThisYearSen, isNull);
      expect(s.changeSincePreviousSen, 20000);
    });

    test('names: optional for schemes, required for other', () async {
      expect(
        () => accounts.create(SavingsAccountKind.other, name: ' ', balanceSen: 0, recordedOn: 20270101),
        throwsArgumentError,
      );
      final id = await accounts.create(
        SavingsAccountKind.epf,
        name: ' Akaun 2 ',
        balanceSen: 0,
        recordedOn: 20270101,
      );
      expect((await accounts.statusById(id, now))!.account.name, 'Akaun 2');
      await accounts.update(id, SavingsAccountKind.epf);
      expect((await accounts.statusById(id, now))!.account.name, isNull);
      expect(() => accounts.recordBalance(id, balanceSen: -1, recordedOn: 20270102), throwsArgumentError);
    });

    test('keeps at least one balance; deleting the account removes its history', () async {
      final id = await accounts.create(SavingsAccountKind.tabungHaji, balanceSen: 100, recordedOn: 20270101);
      await accounts.recordBalance(id, balanceSen: 200, recordedOn: 20270102);
      final records = (await accounts.statusById(id, now))!.records;
      await accounts.deleteRecord(records.first.id);
      await expectLater(accounts.deleteRecord(records.last.id), throwsStateError);
      await accounts.delete(id);
      expect(await accounts.statuses(now), isEmpty);
      expect(await db.query('savings_balances'), isEmpty);
    });
  });
}
