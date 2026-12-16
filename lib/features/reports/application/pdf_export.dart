import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/money/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../transactions/domain/finance_summary.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../domain/report.dart';
import '../presentation/report_labels.dart';

/// The fonts a PDF report is drawn with (the app's own Plus Jakarta Sans).
class PdfFonts {
  const PdfFonts({required this.regular, required this.bold});

  final ByteData regular;
  final ByteData bold;
}

/// Builds a printable A4 report: summary, categories, a period breakdown and
/// every transaction. Amounts carry no symbol; the header names the
/// currency, so every currency prints with the bundled font.
abstract final class PdfExport {
  static const _navy = PdfColor.fromInt(0xFF0A1628);
  static const _emerald = PdfColor.fromInt(0xFF059669);
  static const _rose = PdfColor.fromInt(0xFFE11D48);
  static const _muted = PdfColor.fromInt(0xFF5B7194);
  static const _line = PdfColor.fromInt(0xFFE2E8F0);
  static const _band = PdfColor.fromInt(0xFFF3F6FA);

  static Future<Uint8List> build({
    required Report report,
    required AppLocalizations l10n,
    required String locale,
    required PdfFonts fonts,
    required DateTime generatedAt,
    String? walletName,
  }) {
    final regular = pw.Font.ttf(fonts.regular);
    final bold = pw.Font.ttf(fonts.bold);
    final doc = pw.Document(
      title: l10n.pdfTitle,
      creator: 'MyBudgetly',
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    String amount(int sen, {bool sign = false}) => Money.format(sen, withSymbol: false, showPlusSign: sign);

    final filters = [
      walletName ?? l10n.allWallets,
      switch (report.filterType) {
        TransactionType.income => l10n.income,
        TransactionType.expense => l10n.expense,
        null => l10n.reportAllTypes,
      },
    ].join(' · ');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 30),
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 12),
                child: pw.Text(
                  '${l10n.pdfTitle} · ${report.range.label(locale)}',
                  style: const pw.TextStyle(fontSize: 8, color: _muted),
                ),
              ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              l10n.pdfGenerated(DateFormat.yMMMd(locale).add_Hm().format(generatedAt)),
              style: const pw.TextStyle(fontSize: 8, color: _muted),
            ),
            pw.Text(
              l10n.pdfPage(context.pageNumber, context.pagesCount),
              style: const pw.TextStyle(fontSize: 8, color: _muted),
            ),
          ],
        ),
        build: (context) => [
          // Title block.
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: const pw.BoxDecoration(
              color: _navy,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MyBudgetly',
                        style: const pw.TextStyle(
                          color: PdfColor.fromInt(0xFF34D399),
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        l10n.pdfTitle,
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        report.range.label(locale),
                        style: const pw.TextStyle(color: PdfColor.fromInt(0xFFB7C3D6), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      l10n.pdfAmountsIn(Money.currencyCode),
                      style: const pw.TextStyle(color: PdfColor.fromInt(0xFFB7C3D6), fontSize: 9),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      filters,
                      style: const pw.TextStyle(color: PdfColor.fromInt(0xFFB7C3D6), fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          // Summary.
          pw.Row(
            children: [
              _stat(l10n.income, amount(report.incomeSen), _emerald),
              pw.SizedBox(width: 10),
              _stat(l10n.expense, amount(report.expenseSen), _rose),
              pw.SizedBox(width: 10),
              _stat(l10n.net, amount(report.netSen, sign: true), _navy),
            ],
          ),
          pw.SizedBox(height: 10),
          _keyValues([
            (l10n.reportTransactionsCount, '${report.transactions.length}'),
            if (report.savingsRatePercent != null) (l10n.reportSavingsRate, '${report.savingsRatePercent}%'),
            (l10n.reportDailyAverage, amount(report.averageDailyExpenseSen)),
            if (report.previous != null) (l10n.reportPreviousSpending, amount(report.previous!.expenseSen)),
            if (report.expenseChangePercent != null)
              (
                l10n.reportSpendingChange,
                '${report.expenseChangePercent! > 0 ? '+' : ''}${report.expenseChangePercent}%',
              ),
          ]),
          for (final type in [TransactionType.expense, TransactionType.income])
            if (report.categoryTotals(type).isNotEmpty) ...[
              _heading(
                type == TransactionType.expense ? l10n.spendingByCategory : l10n.reportIncomeByCategory,
              ),
              _table(
                headers: [l10n.exportColCategory, l10n.exportColAmount, l10n.reportShare],
                rows: _categoryRows(report.categoryTotals(type), l10n, amount),
                numeric: const {1, 2},
                flex: const [5, 3, 2],
              ),
            ],
          _heading(report.granularity == ReportGranularity.day ? l10n.reportByDay : l10n.reportByMonth),
          _table(
            headers: [
              report.granularity == ReportGranularity.day ? l10n.exportColDate : l10n.reportMonth,
              l10n.income,
              l10n.expense,
              l10n.net,
            ],
            rows: [
              for (final b in report.buckets)
                if (report.granularity == ReportGranularity.month || b.incomeSen != 0 || b.expenseSen != 0)
                  [
                    report.granularity == ReportGranularity.day
                        ? DateFormat.yMMMd(locale).format(b.start)
                        : DateFormat.yMMM(locale).format(b.start),
                    amount(b.incomeSen),
                    amount(b.expenseSen),
                    amount(b.netSen, sign: true),
                  ],
            ],
            numeric: const {1, 2, 3},
            flex: const [4, 3, 3, 3],
          ),
          _heading(l10n.reportTransactions),
          if (report.transactions.isEmpty)
            pw.Text(l10n.reportNoTransactions, style: const pw.TextStyle(color: _muted, fontSize: 10))
          else
            _table(
              headers: [
                l10n.exportColDate,
                l10n.exportColCategory,
                l10n.exportColWallet,
                l10n.exportColNote,
                l10n.exportColAmount,
              ],
              rows: [
                for (final t in report.transactions)
                  [
                    DateFormat.yMMMd(locale).format(t.occurredAt),
                    t.category.label(l10n),
                    t.wallet.label(l10n),
                    t.note ?? '',
                    amount(t.signedSen, sign: true),
                  ],
              ],
              numeric: const {4},
              flex: const [3, 4, 3, 5, 3],
            ),
        ],
      ),
    );
    return doc.save();
  }

  static List<List<String>> _categoryRows(
    List<CategoryTotal> totals,
    AppLocalizations l10n,
    String Function(int sen, {bool sign}) amount,
  ) {
    final sum = totals.fold<int>(0, (s, c) => s + c.totalSen);
    return [
      for (final c in totals)
        [c.category.label(l10n), amount(c.totalSen), '${sum == 0 ? 0 : c.totalSen * 100 ~/ sum}%'],
    ];
  }

  static pw.Widget _stat(String label, String value, PdfColor color) => pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: const pw.TextStyle(color: _muted, fontSize: 9)),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(color: color, fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    ),
  );

  static pw.Widget _keyValues(List<(String, String)> items) => pw.Wrap(
    spacing: 18,
    runSpacing: 6,
    children: [
      for (final (k, v) in items)
        pw.RichText(
          text: pw.TextSpan(
            children: [
              pw.TextSpan(
                text: '$k: ',
                style: const pw.TextStyle(color: _muted, fontSize: 9),
              ),
              pw.TextSpan(
                text: v,
                style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
    ],
  );

  static pw.Widget _heading(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 6),
    child: pw.Text(
      text,
      style: const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _navy),
    ),
  );

  static pw.Widget _table({
    required List<String> headers,
    required List<List<String>> rows,
    required Set<int> numeric,
    required List<int> flex,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: _line, width: 0.5)),
      headerDecoration: const pw.BoxDecoration(color: _band),
      headerStyle: const pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _navy),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      columnWidths: {for (var i = 0; i < flex.length; i++) i: pw.FlexColumnWidth(flex[i].toDouble())},
      cellAlignments: {for (final i in numeric) i: pw.Alignment.centerRight},
      headerAlignments: {
        for (var i = 0; i < headers.length; i++)
          i: numeric.contains(i) ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
      },
    );
  }
}
