import 'dart:convert';
import 'dart:io';

import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/features/reports/application/csv_export.dart';
import 'package:mybudgetly/features/reports/application/export_delivery.dart';
import 'package:mybudgetly/features/reports/application/pdf_export.dart';
import 'package:mybudgetly/features/reports/domain/report.dart';
import 'package:mybudgetly/features/transactions/domain/category.dart';
import 'package:mybudgetly/features/transactions/domain/finance_summary.dart';
import 'package:mybudgetly/features/transactions/domain/money_transaction.dart';
import 'package:mybudgetly/features/transactions/domain/transaction_type.dart';
import 'package:mybudgetly/features/wallets/domain/wallet.dart';
import 'package:mybudgetly/l10n/generated/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = lookupAppLocalizations(const Locale('en'));
  final ms = lookupAppLocalizations(const Locale('ms'));

  const food = Category(
    id: 5,
    type: TransactionType.expense,
    systemKey: 'food',
    customName: null,
    iconKey: 'food',
    color: Color(0xFFF97316),
    sortOrder: 0,
  );
  const salary = Category(
    id: 1,
    type: TransactionType.income,
    systemKey: 'salary',
    customName: null,
    iconKey: 'salary',
    color: Color(0xFF10B981),
    sortOrder: 0,
  );
  const custom = Category(
    id: 30,
    type: TransactionType.expense,
    systemKey: null,
    customName: '=SUM(A1) "Kopi"',
    iconKey: 'coffee',
    color: Color(0xFF795548),
    sortOrder: 9,
  );
  const cash = Wallet(
    id: 1,
    systemKey: 'cash',
    customName: null,
    kind: WalletKind.cash,
    color: Color(0xFF10B981),
    openingBalanceSen: 0,
    sortOrder: 0,
  );

  MoneyTransaction tx(int id, TransactionType type, int sen, DateTime at, Category c, {String? note}) =>
      MoneyTransaction(
        id: id,
        type: type,
        amountSen: sen,
        category: c,
        wallet: cash,
        note: note,
        occurredAt: at,
      );

  final transactions = [
    tx(3, TransactionType.expense, 1250, DateTime(2026, 3, 9, 8, 5), food, note: 'Nasi lemak, "special"'),
    tx(2, TransactionType.income, 500000, DateTime(2026, 3, 1, 9), salary),
    tx(4, TransactionType.expense, 400, DateTime(2026, 3, 9, 8, 5), custom, note: '-2 for @team\nline two'),
  ];

  tearDown(() => Money.currency = Currency.myr);

  group('CSV', () {
    test('is chronological, quoted, guarded against formulas and signed', () {
      final csv = CsvExport.build(transactions, en);
      final lines = csv.split('\r\n');
      expect(lines.first, '"Date","Time","Type","Category","Wallet","Amount","Currency","Note"');
      expect(lines[1], '2026-03-01,09:00,"Income","Salary","Cash",5000.00,MYR,""');
      expect(
        lines[2],
        '2026-03-09,08:05,"Expense","Food & drinks","Cash",-12.50,MYR,"Nasi lemak, ""special"""',
      );
      // Same time: lower id first. Text that a spreadsheet would run gets an apostrophe.
      expect(
        lines.sublist(3).join('\r\n'),
        startsWith(
          '2026-03-09,08:05,"Expense","\'=SUM(A1) ""Kopi""","Cash",-4.00,MYR,"\'-2 for @team\nline two"',
        ),
      );
      expect(csv.endsWith('\r\n'), isTrue);
    });

    test('uses the device language and the app currency', () {
      Money.currency = Currency.fromCode('IDR');
      final csv = CsvExport.build([tx(1, TransactionType.expense, 1500000, DateTime(2026, 3, 1), food)], ms);
      expect(csv, contains('"Tarikh","Masa","Jenis","Kategori","Dompet","Jumlah","Mata wang","Catatan"'));
      expect(csv, contains('"Perbelanjaan","Makanan & minuman","Tunai",-15000,IDR'));
    });

    test('plain amounts and UTF-8 with a byte order mark', () {
      expect(CsvExport.plainAmount(123456), '1234.56');
      expect(CsvExport.plainAmount(-5), '-0.05');
      expect(CsvExport.plainAmount(0), '0.00');
      Money.currency = Currency.fromCode('JPY');
      expect(CsvExport.plainAmount(-123450), '-1235');
      expect(CsvExport.plainAmount(-40), '0');
      final bytes = CsvExport.encode('é');
      expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      expect(utf8.decode(bytes.sublist(3)), 'é');
    });
  });

  group('PDF', () {
    setUpAll(initializeDateFormatting);

    PdfFonts fontsFromDisk() => PdfFonts(
      regular: ByteData.sublistView(File('assets/fonts/PlusJakartaSans-Regular.ttf').readAsBytesSync()),
      bold: ByteData.sublistView(File('assets/fonts/PlusJakartaSans-Bold.ttf').readAsBytesSync()),
    );

    test('builds a multi-page A4 document for a busy year', () async {
      final many = [
        for (var i = 0; i < 400; i++)
          tx(
            i + 10,
            i.isEven ? TransactionType.expense : TransactionType.income,
            1000 + i,
            DateTime(2026, 1 + i % 12, 1 + i % 28),
            i.isEven ? food : salary,
            note: i % 3 == 0 ? 'Note $i' : null,
          ),
      ];
      final report = Report(
        range: DateRange(DateTime(2026), DateTime(2027)),
        transactions: many,
        today: DateTime(2026, 12, 16),
        previous: const PeriodTotals(incomeSen: 1, expenseSen: 1000),
      );
      final bytes = await PdfExport.build(
        report: report,
        l10n: ms,
        locale: 'ms',
        fonts: fontsFromDisk(),
        generatedAt: DateTime(2026, 12, 16, 10, 30),
        walletName: 'Tunai',
      );
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      // More than one page.
      final text = latin1.decode(bytes);
      expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, greaterThan(3));
    });

    test('an empty period still builds', () async {
      Money.currency = Currency.fromCode('KRW');
      final bytes = await PdfExport.build(
        report: Report(
          range: DateRange.days(DateTime(2026, 3, 5), DateTime(2026, 3, 9)),
          transactions: const [],
          today: DateTime(2026, 3, 9),
        ),
        l10n: en,
        locale: 'en',
        fonts: fontsFromDisk(),
        generatedAt: DateTime(2026, 3, 9),
      );
      expect(bytes.length, greaterThan(1000));
    });

    test('the bundled fonts load from the app assets', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final fonts = await container.read(pdfFontsProvider.future);
      expect(fonts.regular.lengthInBytes, greaterThan(10000));
      expect(fonts.bold.lengthInBytes, greaterThan(10000));
    });
  });
}
