import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/reports/domain/report.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/finance_summary.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_query.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/data/transfer_repository.dart';
import 'package:mybudgetly/features/wallets/data/wallet_repository.dart';
import 'package:mybudgetly/features/wallets/domain/transfer.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  group('DateRange', () {
    test('presets cover whole calendar months and years', () {
      final now = DateTime(2026, 3, 15, 22, 30);
      expect(
        DateRange.forPreset(ReportPreset.thisMonth, now),
        DateRange(DateTime(2026, 3), DateTime(2026, 4)),
      );
      expect(
        DateRange.forPreset(ReportPreset.lastMonth, now),
        DateRange(DateTime(2026, 2), DateTime(2026, 3)),
      );
      expect(
        DateRange.forPreset(ReportPreset.last3Months, now),
        DateRange(DateTime(2026, 1), DateTime(2026, 4)),
      );
      // Crosses the year boundary.
      expect(
        DateRange.forPreset(ReportPreset.last6Months, now),
        DateRange(DateTime(2025, 10), DateTime(2026, 4)),
      );
      expect(DateRange.forPreset(ReportPreset.thisYear, now), DateRange(DateTime(2026), DateTime(2027)));
      expect(DateRange.forPreset(ReportPreset.lastYear, now), DateRange(DateTime(2025), DateTime(2026)));
      expect(DateRange.forPreset(ReportPreset.lastMonth, DateTime(2026, 1, 5)).start, DateTime(2025, 12));
    });

    test('days, months and the previous period', () {
      final march = DateRange(DateTime(2026, 3), DateTime(2026, 4));
      expect(march.days, 31);
      expect(march.months, 1);
      expect(march.lastDay, DateTime(2026, 3, 31));
      expect(march.previous, DateRange(DateTime(2026, 2), DateTime(2026, 3)));
      final quarter = DateRange(DateTime(2026, 1), DateTime(2026, 4));
      expect(quarter.previous, DateRange(DateTime(2025, 10), DateTime(2026, 1)));

      // A custom range of 10 days: the 10 days before it.
      final custom = DateRange.days(DateTime(2026, 3, 5), DateTime(2026, 3, 14));
      expect(custom.days, 10);
      expect(custom.isWholeMonths, isFalse);
      expect(custom.previous, DateRange.days(DateTime(2026, 2, 23), DateTime(2026, 3, 4)));
      // One day, times stripped.
      final day = DateRange.days(DateTime(2026, 3, 5, 18), DateTime(2026, 3, 5, 9));
      expect(day.days, 1);
      expect(day.contains(DateTime(2026, 3, 5, 23, 59)), isTrue);
      expect(day.contains(DateTime(2026, 3, 6)), isFalse);
      expect(() => DateRange(DateTime(2026, 3, 5), DateTime(2026, 3, 5)), throwsArgumentError);
    });
  });

  group('Report maths', () {
    late Database db;
    late TransactionRepository repo;
    late int food;
    late int transport;
    late int salary;

    setUp(() async {
      db = await openTestDatabase();
      repo = TransactionRepository(db);
      Future<int> cat(String key) async =>
          (await db.query('categories', where: 'system_key = ?', whereArgs: [key])).single['id']! as int;
      food = await cat('food');
      transport = await cat('transport');
      salary = await cat('salary');
    });
    tearDown(() async {
      Money.currency = Currency.myr;
      await db.close();
    });

    Future<int> add(TransactionType type, int sen, DateTime at, {int? category, String? note, int? wallet}) =>
        repo.insert(
          TransactionDraft(
            type: type,
            amountSen: sen,
            categoryId: category ?? (type == TransactionType.income ? salary : food),
            walletId: wallet ?? kCashWalletId,
            occurredAt: at,
            note: note,
          ),
        );

    Future<Report> reportFor(DateRange range, DateTime today) async => Report(
      range: range,
      transactions: await repo.search(TransactionQuery(start: range.start, end: range.end)),
      today: today,
      previous: const PeriodTotals(incomeSen: 0, expenseSen: 40000),
    );

    test('totals, rates, averages and daily buckets for a month', () async {
      await add(TransactionType.income, 500000, DateTime(2026, 3, 1, 0, 0));
      await add(TransactionType.expense, 12050, DateTime(2026, 3, 1, 12));
      await add(TransactionType.expense, 30000, DateTime(2026, 3, 10, 9), category: transport);
      await add(TransactionType.expense, 7950, DateTime(2026, 3, 10, 20));
      // Just outside the month on both sides.
      await add(TransactionType.expense, 99900, DateTime(2026, 2, 28, 23, 59, 59));
      await add(TransactionType.expense, 99900, DateTime(2026, 4, 1));

      final range = DateRange(DateTime(2026, 3), DateTime(2026, 4));
      final r = await reportFor(range, DateTime(2026, 3, 10, 21));
      expect(r.incomeSen, 500000);
      expect(r.expenseSen, 50000);
      expect(r.netSen, 450000);
      expect(r.savingsRatePercent, 90);
      // 10 days so far this month.
      expect(r.elapsedDays, 10);
      expect(r.averageDailyExpenseSen, 5000);
      expect(r.largestExpense!.amountSen, 30000);
      // 500 now vs 400 before.
      expect(r.expenseChangePercent, 25);

      expect(r.granularity, ReportGranularity.day);
      expect(r.buckets, hasLength(31));
      expect(r.buckets[0].incomeSen, 500000);
      expect(r.buckets[0].expenseSen, 12050);
      expect(r.buckets[9].expenseSen, 37950);
      expect(r.buckets[30].expenseSen, 0);
      expect(r.cashFlow.first, 500000 - 12050);
      expect(r.cashFlow.last, 450000);

      final byCategory = r.categoryTotals(TransactionType.expense);
      expect(byCategory.map((c) => c.category.id), [transport, food]);
      expect(byCategory.map((c) => c.totalSen), [30000, 20000]);
      expect(r.categoryTotals(TransactionType.income).single.totalSen, 500000);
    });

    test('a past period uses all its days; spending more than income is negative', () async {
      await add(TransactionType.income, 10000, DateTime(2026, 2, 3));
      await add(TransactionType.expense, 15000, DateTime(2026, 2, 20));
      final r = await reportFor(DateRange(DateTime(2026, 2), DateTime(2026, 3)), DateTime(2026, 6, 1));
      expect(r.elapsedDays, 28);
      expect(r.averageDailyExpenseSen, 15000 ~/ 28);
      expect(r.savingsRatePercent, -50);
    });

    test('long ranges are bucketed by month', () async {
      await add(TransactionType.expense, 1000, DateTime(2025, 1, 31, 23, 59));
      await add(TransactionType.expense, 2000, DateTime(2025, 12, 1));
      final r = await reportFor(DateRange(DateTime(2025), DateTime(2026)), DateTime(2026, 2));
      expect(r.granularity, ReportGranularity.month);
      expect(r.buckets, hasLength(12));
      expect(r.buckets.first.expenseSen, 1000);
      expect(r.buckets.last.expenseSen, 2000);
      expect(r.buckets.last.start, DateTime(2025, 12));
      // No income: no savings rate; nothing to compare against shows null.
      expect(r.savingsRatePercent, isNull);
      final none = Report(range: r.range, transactions: const [], today: DateTime(2026, 2));
      expect(none.isEmpty, isTrue);
      expect(none.expenseChangePercent, isNull);
      expect(none.largestExpense, isNull);
    });
  });

  group('TransactionRepository.search', () {
    late Database db;
    late TransactionRepository repo;
    late int food;
    late int salary;
    late int bank;

    setUp(() async {
      db = await openTestDatabase();
      repo = TransactionRepository(db);
      food = (await db.query('categories', where: "system_key = 'food'")).single['id']! as int;
      salary = (await db.query('categories', where: "system_key = 'salary'")).single['id']! as int;
      bank = await WalletRepository(db).create(
        const WalletDraft(
          kind: WalletKind.bank,
          name: 'Maybank',
          colorValue: 0xFF000000,
          openingBalanceSen: 0,
        ),
      );
    });
    tearDown(() => db.close());

    Future<int> add(TransactionType type, int sen, DateTime at, {String? note, int? wallet}) => repo.insert(
      TransactionDraft(
        type: type,
        amountSen: sen,
        categoryId: type == TransactionType.income ? salary : food,
        walletId: wallet ?? kCashWalletId,
        occurredAt: at,
        note: note,
      ),
    );

    test('filters by dates, wallet, type and category, newest first', () async {
      final a = await add(TransactionType.expense, 1000, DateTime(2026, 3, 1), note: 'Nasi lemak');
      final b = await add(TransactionType.income, 50000, DateTime(2026, 3, 2), wallet: bank);
      final c = await add(TransactionType.expense, 2500, DateTime(2026, 3, 31, 23, 59), wallet: bank);
      await add(TransactionType.expense, 900, DateTime(2026, 4, 1));
      // Transfers are never listed.
      await TransferRepository(db).insert(
        TransferDraft(
          fromWalletId: kCashWalletId,
          toWalletId: bank,
          amountSen: 777,
          occurredAt: DateTime(2026, 3, 5),
        ),
      );

      List<int> ids(List<MoneyTransaction> list) => list.map((t) => t.id).toList();
      final march = TransactionQuery(start: DateTime(2026, 3), end: DateTime(2026, 4));
      expect(ids(await repo.search(march)), [c, b, a]);
      expect(ids(await repo.search(TransactionQuery(start: march.start, end: march.end, walletId: bank))), [
        c,
        b,
      ]);
      expect(
        ids(
          await repo.search(
            TransactionQuery(start: march.start, end: march.end, type: TransactionType.expense),
          ),
        ),
        [c, a],
      );
      expect(ids(await repo.search(TransactionQuery(categoryId: salary))), [b]);
      expect(await repo.search(const TransactionQuery(limit: 2)), hasLength(2));
      expect(await repo.search(const TransactionQuery()), hasLength(4));
    });

    test('text matches notes case-insensitively, exact amounts and given names', () async {
      final nasi = await add(TransactionType.expense, 1250, DateTime(2026, 3, 1), note: 'Nasi Lemak');
      final percent = await add(TransactionType.expense, 300, DateTime(2026, 3, 2), note: '50% off_sale');
      final pay = await add(TransactionType.income, 50000, DateTime(2026, 3, 3), wallet: bank);
      final other = await add(TransactionType.expense, 1250, DateTime(2026, 3, 4), note: 'Teh tarik');

      Future<Set<int>> find(String text, {Set<int> cats = const {}, Set<int> wallets = const {}}) async =>
          (await repo.search(TransactionQuery(text: text, textCategoryIds: cats, textWalletIds: wallets)))
              .map((t) => t.id)
              .toSet();

      expect(await find('lemak'), {nasi});
      expect(await find('NASI'), {nasi});
      // % and _ are literal, not wildcards.
      expect(await find('%'), {percent});
      expect(await find('f_s'), {percent});
      expect(await find('o%s'), isEmpty);
      // An exact amount.
      expect(await find('12.50'), {nasi, other});
      expect(await find('500'), {pay});
      // Names matched in the app arrive as ids.
      expect(await find('gaji', cats: {salary}), {pay});
      expect(await find('may', wallets: {bank}), {pay});
      expect(await find('zzz'), isEmpty);
    });
  });
}
