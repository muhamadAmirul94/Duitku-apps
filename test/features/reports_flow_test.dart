import 'dart:convert';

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
  late int food;
  late int transport;
  late int salary;
  late int bank;
  final now = DateTime(2026, 12, 16, 10);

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
    Future<int> cat(String key) async =>
        (await db.query('categories', where: 'system_key = ?', whereArgs: [key])).single['id']! as int;
    food = await cat('food');
    transport = await cat('transport');
    salary = await cat('salary');
    bank = await WalletRepository(db).create(
      const WalletDraft(kind: WalletKind.bank, name: 'Maybank', colorValue: 0xFF1E3A5F, openingBalanceSen: 0),
    );
  });
  tearDown(() => db.close());

  Future<void> add(TransactionType type, int sen, DateTime at, int category, {String? note, int? wallet}) =>
      TransactionRepository(db).insert(
        TransactionDraft(
          type: type,
          amountSen: sen,
          categoryId: category,
          walletId: wallet ?? kCashWalletId,
          occurredAt: at,
          note: note,
        ),
      );

  Future<void> seed() async {
    await add(TransactionType.income, 500000, DateTime(2026, 12, 1, 9), salary, wallet: bank);
    await add(TransactionType.expense, 1250, DateTime(2026, 12, 2, 13), food, note: 'Nasi lemak');
    await add(
      TransactionType.expense,
      30000,
      DateTime(2026, 12, 10, 8),
      transport,
      wallet: bank,
      note: 'Petrol',
    );
    await add(TransactionType.expense, 8750, DateTime(2026, 12, 15, 20), food, note: 'Dinner');
    // Last month, for the comparison.
    await add(TransactionType.expense, 20000, DateTime(2026, 11, 20), food);
  }

  Future<void> openReports(WidgetTester tester, {FakeExportDelivery? exports}) async {
    await pumpApp(tester, db, now: now, exports: exports);
    await passSplash(tester);
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
  }

  /// The report scrolls vertically below two horizontal chip rows.
  Future<void> scrollReport(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(of: find.byKey(const Key('reportList')), matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
  }

  String headline(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('reportHeadline'))).data!;

  testWidgets('shows totals, insights and categories for this month', (tester) async {
    await seed();
    await openReports(tester);

    expect(headline(tester), '+RM 4,600.00');
    expect(find.text('RM 5,000.00'), findsOneWidget);
    expect(find.text('RM 400.00'), findsOneWidget);
    expect(find.text('You kept 92% of your income'), findsOneWidget);
    // 400 over 16 days.
    expect(find.text('RM 25.00 spent a day on average'), findsOneWidget);
    // 400 against 200 in November.
    expect(find.text('Spending up 100% on the previous period'), findsOneWidget);
    expect(find.text('Largest expense: RM 300.00 on Transport'), findsOneWidget);

    await scrollReport(tester, find.byKey(Key('categoryRow_$food')));
    expect(find.text('Transport'), findsWidgets);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);

    // Income categories.
    await tester.tap(
      find.descendant(of: find.byKey(const Key('categoryTypeToggle')), matching: find.text('Income')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(Key('categoryRow_$salary')), findsOneWidget);
    expect(find.byKey(Key('categoryRow_$food')), findsNothing);
  });

  testWidgets('presets and filters change the report', (tester) async {
    await seed();
    await openReports(tester);

    await tester.tap(find.byKey(const Key('type_expense')));
    await tester.pumpAndSettle();
    expect(headline(tester), 'RM 400.00');
    expect(find.text('Total spent'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('walletFilterChip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('walletFilterChip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('walletOption_$bank')));
    await tester.pumpAndSettle();
    expect(headline(tester), 'RM 300.00');

    await tester.tap(find.byKey(const Key('walletFilterChip')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All wallets').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('preset_lastMonth')));
    await tester.pumpAndSettle();
    expect(headline(tester), 'RM 200.00');

    // Nothing at all last year.
    await tester.dragUntilVisible(
      find.byKey(const Key('preset_lastYear')),
      find.byKey(const Key('periodBar')),
      const Offset(-100, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('preset_lastYear')));
    await tester.pumpAndSettle();
    expect(find.text('No transactions in this period'), findsOneWidget);
    final export = tester.widget<IconButton>(find.byKey(const Key('exportButton')));
    expect(export.onPressed, isNull);
  });

  testWidgets('a category opens with its total, share and transactions', (tester) async {
    await seed();
    await openReports(tester);
    await scrollReport(tester, find.byKey(Key('categoryRow_$food')));
    await tester.tap(find.byKey(Key('categoryRow_$food')));
    await tester.pumpAndSettle();

    expect(find.text('Food & drinks'), findsWidgets);
    expect(tester.widget<Text>(find.byKey(const Key('categoryTotal'))).data, 'RM 100.00');
    expect(find.text('25% of your spending in this period'), findsOneWidget);
    expect(find.text('2 transactions, RM 50.00 each on average'), findsOneWidget);
    expect(find.text('Down 50% on the previous period'), findsOneWidget);
    await scrollTo(tester, find.textContaining('Dinner'));
    expect(find.textContaining('Nasi lemak'), findsOneWidget);

    // Editing a transaction from here updates the drill-down.
    await tester.tap(find.textContaining('Dinner'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amountField')), '17.50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('categoryTotal'))).data, 'RM 30.00');
  });

  testWidgets('exports CSV to share and a PDF to save', (tester) async {
    await seed();
    final exports = FakeExportDelivery();
    await openReports(tester, exports: exports);

    await tester.tap(find.byKey(const Key('exportButton')));
    await tester.pumpAndSettle();
    expect(find.text('December 2026 · 4 transactions'), findsOneWidget);
    await tester.tap(find.text('CSV'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportShare')));
    await tester.pumpAndSettle();

    final csv = exports.shared.single;
    expect(csv.fileName, 'MyBudgetly_20261201-20261231.csv');
    expect(csv.mimeType, 'text/csv');
    final text = utf8.decode(csv.bytes.sublist(3));
    expect(text.split('\r\n').where((l) => l.isNotEmpty), hasLength(5));
    expect(text, contains('2026-12-02,13:00,"Expense","Food & drinks","Cash",-12.50,MYR,"Nasi lemak"'));
    expect(text, isNot(contains('2026-11-20')));

    // The user cancels the save dialog: nothing is reported as saved.
    exports.saveResult = false;
    await tester.tap(find.byKey(const Key('exportButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportSave')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('File saved'), findsNothing);

    exports.saveResult = true;
    await tester.tap(find.byKey(const Key('exportButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exportSave')));
    // The PDF is built from real fonts, outside the fake clock.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    final pdf = exports.saved.single;
    expect(pdf.fileName, 'MyBudgetly_20261201-20261231.pdf');
    expect(ascii.decode(pdf.bytes.sublist(0, 5)), '%PDF-');
    expect(find.text('File saved'), findsOneWidget);
  });

  testWidgets('searches by note, category name and amount with filters', (tester) async {
    await seed();
    await pumpApp(tester, db, now: now);
    await passSplash(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchButton')));
    await tester.pumpAndSettle();
    expect(find.text('Search your transactions'), findsOneWidget);

    Future<void> type(String text) async {
      await tester.enterText(find.byKey(const Key('searchField')), text);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    String summary() => tester.widget<Text>(find.byKey(const Key('searchSummary'))).data!;

    await type('lemak');
    expect(summary(), '1 result · Expense RM 12.50');
    // A translated built-in category name.
    await type('food');
    expect(summary(), '3 results · Expense RM 300.00');
    // A wallet name.
    await type('maybank');
    expect(summary(), '2 results · Income RM 5,000.00 · Expense RM 300.00');
    await tester.tap(find.byKey(const Key('searchType_expense')));
    await tester.pumpAndSettle();
    expect(summary(), '1 result · Expense RM 300.00');
    // An exact amount.
    await tester.tap(find.byKey(const Key('searchType_expense')));
    await type('87.50');
    expect(summary(), '1 result · Expense RM 87.50');
    await type('nothing like this');
    expect(find.text('No matching transactions'), findsOneWidget);

    // Filters alone list everything they match.
    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchCategoryChip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('categoryOption_$food')));
    await tester.pumpAndSettle();
    expect(summary(), '3 results · Expense RM 300.00');
  });

  testWidgets('works in Bahasa Melayu, including category names in search', (tester) async {
    await db.update('settings', {'value': 'ms'}, where: "key = 'language'");
    await seed();
    await pumpApp(tester, db, now: now);
    await passSplash(tester);
    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Anda simpan 92% daripada pendapatan'), findsOneWidget);
    expect(find.text('Disember 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Cari'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('searchField')), 'makanan');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('searchSummary'))).data,
      '3 hasil · Perbelanjaan RM 300.00',
    );
  });
}
