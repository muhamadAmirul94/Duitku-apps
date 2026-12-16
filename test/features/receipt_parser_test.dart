import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/features/receipts/domain/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lines read in order, without positions.
List<OcrLine> plain(String text) => [for (final l in text.split('\n')) OcrLine(l)];

/// A two-column receipt: [rows] of (left text, right text) laid out the way
/// ML Kit reports them, with the amount as a separate line on the same row.
List<OcrLine> columns(List<(String, String?)> rows) {
  final lines = <OcrLine>[];
  for (var i = 0; i < rows.length; i++) {
    final top = 100.0 + i * 40;
    final (left, right) = rows[i];
    lines.add(OcrLine(left, left: 20, top: top, right: 300, bottom: top + 28));
    if (right != null) lines.add(OcrLine(right, left: 520, top: top + 3, right: 640, bottom: top + 30));
  }
  // ML Kit groups by block, so right-hand amounts often come after all labels.
  return [...lines.where((l) => l.left < 500), ...lines.where((l) => l.left >= 500)];
}

void main() {
  final today = DateTime(2026, 12, 16);
  ReceiptSuggestion parse(List<OcrLine> lines, {Currency currency = Currency.myr}) =>
      ReceiptParser.parse(lines, currency: currency, today: today);

  test('a supermarket receipt with the total in a separate column', () {
    final s = parse(
      columns([
        ('MYDIN MOHAMED HOLDINGS BHD (3870-V)', null),
        ('Lot 1, Jalan Bukit Tinggi, Klang', null),
        ('Tel: 03-3323 1234', null),
        ('Date: 14/12/2026 18:32', null),
        ('MILO 1KG', '23.90'),
        ('GARDENIA CLASSIC', '4.20'),
        ('Subtotal', '28.10'),
        ('SST 6%', '0.00'),
        ('Rounding', '-0.00'),
        ('TOTAL', 'RM 28.10'),
        ('CASH', '50.00'),
        ('CHANGE', '21.90'),
      ]),
    );
    expect(s.amountSen, 2810);
    expect(s.date, DateTime(2026, 12, 14));
    expect(s.merchant, 'Mydin Mohamed Holdings');
  });

  test('a Malay restaurant receipt with "Jumlah" and a named month', () {
    final s = parse(
      plain('''
RESTORAN NASI KANDAR PELITA
No. 149 Jalan Ampang
Resit No: 102938
Tarikh: 9 Dis 2026  20:15
Nasi Kandar Ayam        12.50
Teh Tarik Ais            3.80
Jumlah Kecil            16.30
Caj Perkhidmatan 10%     1.63
Jumlah Besar RM17.95
Tunai                   20.00
Baki                     2.05'''),
    );
    expect(s.amountSen, 1795);
    expect(s.date, DateTime(2026, 12, 9));
    expect(s.merchant, 'Restoran Nasi Kandar Pelita');
  });

  test('a petrol receipt with a total on the next line and an ISO date', () {
    final s = parse(
      plain('''
SHELL KEPONG
GST Reg: 000123456789
2026-11-30 07:45:12
Pump 3  FuelSave 95
Litres 28.21
Total Amount
RM 60.00
VISA ************1234'''),
    );
    expect(s.amountSen, 6000);
    expect(s.date, DateTime(2026, 11, 30));
    expect(s.merchant, 'Shell Kepong');
  });

  test('"Total incl. SST" counts; "Total SST", quantities and items do not', () {
    final s = parse(
      plain('''
KEDAI ABC SDN. BHD.
Total Qty: 3
Total Items 3
Total SST 1.50
Total incl. SST 26.50'''),
    );
    expect(s.amountSen, 2650);
    expect(s.merchant, 'Kedai Abc');
  });

  test('the grand total wins over a plain total', () {
    final s = parse(plain('Total 40.00\nService 4.00\nGrand Total 1,244.00'));
    expect(s.amountSen, 124400);
  });

  test('without any "total", the largest amount that is not cash or change', () {
    final s = parse(plain('KOPITIAM\nKopi O 2.20\nRoti bakar 4.50\nCash 10.00\nChange 3.30'));
    expect(s.amountSen, 450);
  });

  test('times, phone numbers, percentages and dates are not amounts', () {
    final s = parse(plain('Tel 03-1234 5678\n10:45\nSST 6%\n12/12/2026'));
    expect(s.amountSen, isNull);
    expect(s.date, DateTime(2026, 12, 12));
  });

  test('dates: day first, month names, US order when unambiguous, never in the future', () {
    expect(parse(plain('05/12/26')).date, DateTime(2026, 12, 5));
    expect(parse(plain('05-12-2026')).date, DateTime(2026, 12, 5));
    expect(parse(plain('12/25/2025')).date, DateTime(2025, 12, 25));
    expect(parse(plain('3 OGOS 2026')).date, DateTime(2026, 8, 3));
    expect(parse(plain('03-Mar-2026')).date, DateTime(2026, 3, 3));
    expect(parse(plain('Date: 17/12/2026')).date, isNull);
    expect(parse(plain('31/02/2026')).date, isNull);
    expect(parse(plain('01/01/2015')).date, isNull);
    // A labelled date beats an earlier one.
    expect(parse(plain('Printed 16/12/2026\nTarikh: 15/12/2026')).date, DateTime(2026, 12, 15));
  });

  test('currencies without decimals read grouped whole amounts', () {
    final s = parse(plain('INDOMARET\nTotal Rp 15.000\nTunai 20.000'), currency: Currency.fromCode('IDR'));
    expect(s.amountSen, 1500000);
    // A quantity is not a price.
    expect(parse(plain('Total 3'), currency: Currency.fromCode('JPY')).amountSen, isNull);
  });

  test('comma decimals and amounts in the same line as the label', () {
    expect(parse(plain('TOTAL: RM12,90')).amountSen, 1290);
    expect(parse(plain('Amount Due 7.5')).amountSen, isNull);
  });

  test('merchant skips headers, numbers and addresses', () {
    expect(parse(plain('TAX INVOICE\n12345\n99 SPEEDMART SDN BHD\nTotal 5.00')).merchant, '99 Speedmart');
    expect(parse(plain('Receipt\nTel 012\n')).merchant, isNull);
    expect(parse(plain('Kafe Daun Pisang')).merchant, 'Kafe Daun Pisang');
  });

  test('empty text gives nothing', () {
    expect(parse(const []).isEmpty, isTrue);
    expect(parse(plain('   \n ')).isEmpty, isTrue);
  });
}
