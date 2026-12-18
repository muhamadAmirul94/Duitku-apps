import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mybudgetly/core/utils/budget_cycle.dart';
import 'package:mybudgetly/features/insights/domain/insights.dart';
import 'package:mybudgetly/features/transactions/data/transaction_repository.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_app.dart';

void main() {
  final now = DateTime(2026, 12, 16, 10);
  const food = 10;
  const transport = 11;
  const fun = 12;

  SpendRow row(int cat, int sen, DateTime at, {String? note, bool fromBill = false, bool isDebt = false}) =>
      SpendRow(
        categoryId: cat,
        walletId: 1,
        amountSen: sen,
        at: at,
        note: note,
        fromBill: fromBill,
        isDebt: isDebt,
      );

  List<Insight> compute(
    List<SpendRow> rows, {
    DateTime? at,
    Set<int> budgeted = const {},
    Set<int> eligible = const {food, transport, fun},
    List<KnownBill> bills = const [],
    BudgetCycle cycle = BudgetCycle.calendar,
  }) => InsightEngine.compute(
    now: at ?? now,
    cycle: cycle,
    expenses: rows,
    budgetCategoryIds: budgeted,
    eligibleCategoryIds: eligible,
    bills: bills,
  );

  /// Food RM300 and transport RM100 by the 10th of Sep, Oct and Nov, plus some later spending.
  List<SpendRow> usualMonths() => [
    for (final m in [9, 10, 11]) ...[
      row(food, 30000, DateTime(2026, m, 10)),
      row(transport, 10000, DateTime(2026, m, 3)),
      row(food, 50000, DateTime(2026, m, 25)),
    ],
  ];

  group('unusual spending', () {
    test('flags a category well above what is usual by this day', () {
      final rows = [
        ...usualMonths(),
        row(food, 60000, DateTime(2026, 12, 8)),
        row(transport, 10000, DateTime(2026, 12, 2)),
      ];
      final unusual = compute(rows).whereType<UnusualSpending>().toList();
      // Food doubled; all spending is 175% of usual (70,000 vs 40,000) so it is flagged too.
      expect(unusual.map((u) => u.categoryId), [null, food]);
      final f = unusual.last;
      expect(f.spentSen, 60000);
      expect(f.usualSen, 30000);
      expect(f.percentAbove, 100);
      expect(f.id, 'unusual:$food:202612');
      // Spending after the 16th in earlier months is not part of "usual by this day".
      expect(unusual.first.usualSen, 40000);
    });

    test('stays quiet for small changes, early days and new users', () {
      final small = [...usualMonths(), row(food, 33000, DateTime(2026, 12, 8))];
      expect(compute(small).whereType<UnusualSpending>(), isEmpty);
      final early = [...usualMonths(), row(food, 90000, DateTime(2026, 12, 2))];
      expect(compute(early, at: DateTime(2026, 12, 3, 9)).whereType<UnusualSpending>(), isEmpty);
      final newUser = [row(food, 1000, DateTime(2026, 11, 2)), row(food, 90000, DateTime(2026, 12, 2))];
      expect(compute(newUser).whereType<UnusualSpending>(), isEmpty);
    });

    test('debt repayments are never counted', () {
      final rows = [...usualMonths(), row(food, 300000, DateTime(2026, 12, 8), isDebt: true)];
      expect(compute(rows).whereType<UnusualSpending>(), isEmpty);
    });

    test('follows the budget month', () {
      // With months starting on the 25th, 16 Dec is in "December" (25 Nov – 24 Dec), and the
      // RM500 food on 25 Nov belongs to it.
      final rows = [...usualMonths(), row(food, 50000, DateTime(2026, 12, 1))];
      final cycle = compute(rows, cycle: const BudgetCycle(25)).whereType<UnusualSpending>().toList();
      expect(cycle.where((u) => u.categoryId == food).single.spentSen, 100000);
    });
  });

  group('repeating payments', () {
    List<SpendRow> netflix({bool december = true}) => [
      for (final m in [9, 10, 11, if (december) 12])
        row(fun, 5500, DateTime(2026, m, 5, 20), note: ' Netflix '),
    ];

    test('finds a monthly payment that is not a bill', () {
      final found = compute(netflix()).whereType<RecurringPayment>().single;
      expect(found.name, 'Netflix');
      expect(found.amountSen, 5500);
      expect(found.months, 4);
      expect(found.usualDay, 5);
      expect(found.looksMissed, isFalse);
      expect(found.id, 'recurring:netflix:5500');
      // Paid this month, so the bill starts next month.
      expect(found.nextDue(now), DateTime(2027, 1, 5));
    });

    test('a payment not recorded this month looks missed after a few days', () {
      final missed = compute(netflix(december: false)).whereType<RecurringPayment>().single;
      expect(missed.looksMissed, isTrue);
      expect(missed.missedSince, DateTime(2026, 12, 5));
      expect(missed.id, 'missed:netflix:5500:202612');
      expect(missed.nextDue(now), DateTime(2026, 12, 5));
      // Within the grace days it is only "found".
      final soon = compute(netflix(december: false), at: DateTime(2026, 12, 8, 9));
      expect(soon.whereType<RecurringPayment>().single.looksMissed, isFalse);
      // Missed payments come first.
      expect(
        compute([...usualMonths(), ...netflix(december: false), row(food, 99000, DateTime(2026, 12, 9))])
            .first,
        isA<RecurringPayment>(),
      );
    });

    test('needs three months, a note, the same amount, and no matching bill', () {
      expect(compute(netflix().take(2).toList()).whereType<RecurringPayment>(), isEmpty);
      final noNote = [
        for (final m in [9, 10, 11]) row(fun, 5500, DateTime(2026, m, 5)),
      ];
      expect(compute(noNote).whereType<RecurringPayment>(), isEmpty);
      final changing = [
        for (final m in [9, 10, 11]) row(fun, 5000 + m, DateTime(2026, m, 5), note: 'Netflix'),
      ];
      expect(compute(changing).whereType<RecurringPayment>(), isEmpty);
      final byName = [const KnownBill(name: 'NETFLIX', amountSen: 6000, categoryId: food)];
      expect(compute(netflix(), bills: byName).whereType<RecurringPayment>(), isEmpty);
      final byAmount = [const KnownBill(name: 'Streaming', amountSen: 5500, categoryId: fun)];
      expect(compute(netflix(), bills: byAmount).whereType<RecurringPayment>(), isEmpty);
      final paidByBill = [
        for (final m in [9, 10, 11]) row(fun, 5500, DateTime(2026, m, 5), note: 'Netflix', fromBill: true),
      ];
      expect(compute(paidByBill).whereType<RecurringPayment>(), isEmpty);
      // Stopped: nothing last month or this month.
      final stopped = [
        for (final m in [6, 7, 8]) row(fun, 5500, DateTime(2026, m, 5), note: 'Netflix'),
      ];
      expect(compute(stopped).whereType<RecurringPayment>(), isEmpty);
    });

    test('a usual day past the end of a short month is the last day', () {
      final rows = [
        for (final m in [8, 10, 12]) row(fun, 1000, DateTime(2026, m, 31), note: 'Gym'),
      ];
      final gym = compute(rows, at: DateTime(2027, 1, 10)).whereType<RecurringPayment>().single;
      expect(gym.nextDue(DateTime(2027, 2, 2)), DateTime(2027, 2, 28));
    });
  });

  group('budget suggestions', () {
    test('suggests a tidy budget for categories spent on every month', () {
      final suggestions = compute(usualMonths()).whereType<BudgetSuggestion>().toList();
      expect(suggestions.map((s) => s.categoryId), [food, transport]);
      expect(suggestions.first.averageSen, 80000);
      expect(suggestions.first.suggestedSen, 80000);
      expect(
        compute(usualMonths(), budgeted: {food}).whereType<BudgetSuggestion>().single.categoryId,
        transport,
      );
      expect(
        compute(usualMonths(), eligible: {transport}).whereType<BudgetSuggestion>().single.categoryId,
        transport,
      );
      final twoMonths = usualMonths().where((r) => r.at.month != 9).toList();
      expect(compute(twoMonths).whereType<BudgetSuggestion>(), isEmpty);
    });

    test('tidy amounts round up to two significant whole units', () {
      expect(InsightEngine.tidyUp(62340), 63000);
      expect(InsightEngine.tidyUp(123400), 130000);
      expect(InsightEngine.tidyUp(8500), 8500);
      expect(InsightEngine.tidyUp(8501), 8600);
      expect(InsightEngine.tidyUp(150000000), 150000000);
      expect(InsightEngine.tidyUp(1), 100);
    });
  });

  group('screens', () {
    late Database db;
    late TransactionRepository txns;
    late Category entertainment;
    late Category foodCat;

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
      final expense = await txns.categories(TransactionType.expense);
      entertainment = expense.firstWhere((c) => c.systemKey == 'entertainment');
      foodCat = expense.firstWhere((c) => c.systemKey == 'food');
    });
    tearDown(() => db.close());

    Future<void> spend(Category c, int sen, DateTime at, [String? note]) => txns.insert(
      TransactionDraft(
        type: TransactionType.expense,
        amountSen: sen,
        categoryId: c.id,
        walletId: kCashWalletId,
        occurredAt: at,
        note: note,
      ),
    );

    Future<void> seedNetflix() async {
      for (final m in [9, 10, 11]) {
        await spend(entertainment, 5500, DateTime(2026, m, 5, 20), 'Netflix');
      }
    }

    Future<Map<String, dynamic>> prefs() async {
      final rows = await db.query('settings', where: "key = 'insights_v1'");
      return rows.isEmpty ? {} : jsonDecode(rows.single['value'] as String) as Map<String, dynamic>;
    }

    testWidgets('a missed monthly payment becomes an overdue bill after confirming', (tester) async {
      await seedNetflix();
      await pumpApp(tester, db, now: now);
      await passSplash(tester);
      await scrollTo(tester, find.byKey(const Key('insightsCard')));
      expect(find.text("Netflix isn't recorded this month"), findsOneWidget);

      await tester.tap(find.byKey(const Key('insightAddBill_missed:netflix:5500:202612')));
      await tester.pumpAndSettle();
      expect(find.text('Add Netflix as a bill?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirmInsightBill')));
      await tester.pumpAndSettle();

      final bill = (await db.query('bills')).single;
      expect(bill['name'], 'Netflix');
      expect(bill['amount_sen'], 5500);
      expect(bill['category_id'], entertainment.id);
      expect(bill['frequency'], 'monthly');
      expect(bill['start_date'], 20261205);
      expect(bill['remind_days'], 1);
      // Nothing was paid.
      expect(await db.query('transactions', where: 'bill_id IS NOT NULL'), isEmpty);
      expect(find.text("Netflix isn't recorded this month"), findsNothing);
      // Spent on every month, so a budget is still suggested for it.
      expect(find.text('Set a budget for Entertainment?'), findsOneWidget);
    });

    testWidgets('insights can be dismissed, brought back and turned off', (tester) async {
      await seedNetflix();
      for (final m in [9, 10, 11]) {
        await spend(foodCat, 62340, DateTime(2026, m, 12));
      }
      await pumpApp(tester, db, now: now);
      await passSplash(tester);
      await scrollAndTap(tester, find.text('See all (3)'));
      expect(find.text('Set a budget for Food & drinks?'), findsOneWidget);

      // A budget, after confirming the suggested amount.
      await tester.tap(find.byKey(Key('insightSetBudget_budget:${foodCat.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmInsightBudget')));
      await tester.pumpAndSettle();
      final budget = (await db.query('budgets')).single;
      expect(budget['category_id'], foodCat.id);
      expect(budget['amount_sen'], 63000);
      expect(budget['start_month'], 202612);
      expect(find.text('Set a budget for Food & drinks?'), findsNothing);

      await tester.tap(find.byKey(const Key('insightDismiss_missed:netflix:5500:202612')));
      await tester.pumpAndSettle();
      expect(find.text("Netflix isn't recorded this month"), findsNothing);
      expect((await prefs())['dismissed'], ['missed:netflix:5500:202612']);

      await tester.tap(find.byKey(const Key('insightsRestore')));
      await tester.pumpAndSettle();
      expect(find.text("Netflix isn't recorded this month"), findsOneWidget);
      expect((await prefs())['dismissed'], isEmpty);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('insightsSwitch')));
      await tester.tap(find.byKey(const Key('insightsSwitch')));
      await tester.pumpAndSettle();
      expect((await prefs())['enabled'], isFalse);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insightsCard'), skipOffstage: false), findsNothing);
      // Records are untouched.
      expect(await db.query('transactions'), hasLength(6));
    });
  });
}
