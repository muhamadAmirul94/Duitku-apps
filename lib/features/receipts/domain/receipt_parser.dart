import 'package:flutter/foundation.dart';

import '../../../core/money/currency.dart';

/// One line of text read from a receipt photo, with its position in the
/// image (pixels, origin top left).
@immutable
class OcrLine {
  const OcrLine(this.text, {this.left = 0, this.top = 0, this.right = 0, this.bottom = 0});

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2;
  double get height => bottom - top;
  bool get hasBox => bottom > top;
}

/// What a receipt seems to say. The user always confirms before anything is
/// used.
@immutable
class ReceiptSuggestion {
  const ReceiptSuggestion({this.amountSen, this.date, this.merchant});

  static const none = ReceiptSuggestion();

  /// The total paid, in sen.
  final int? amountSen;

  /// The calendar day on the receipt (local midnight).
  final DateTime? date;

  /// The shop's name, from the top of the receipt.
  final String? merchant;

  bool get isEmpty => amountSen == null && date == null && merchant == null;
}

/// Finds the total, date and shop name in text read from a Malaysian (or
/// similar) receipt. Pure Dart; works on Malay and English receipts.
abstract final class ReceiptParser {
  static ReceiptSuggestion parse(List<OcrLine> lines, {required Currency currency, required DateTime today}) {
    final cleaned = [
      for (final l in lines)
        if (l.text.trim().isNotEmpty) l,
    ];
    if (cleaned.isEmpty) return ReceiptSuggestion.none;
    // Reading order: top to bottom, then left to right.
    final ordered = [...cleaned]
      ..sort((a, b) {
        if (a.hasBox && b.hasBox && (a.centerY - b.centerY).abs() > (a.height + b.height) / 4) {
          return a.centerY.compareTo(b.centerY);
        }
        return a.hasBox && b.hasBox ? a.left.compareTo(b.left) : 0;
      });
    return ReceiptSuggestion(
      amountSen: _total(ordered, currency),
      date: _date(ordered, today),
      merchant: _merchant(ordered),
    );
  }

  // --------------------------------------------------------------- amount

  static const _strongTotal = [
    'grand total',
    'jumlah besar',
    'jumlah keseluruhan',
    'jumlah perlu dibayar',
    'jumlah bayaran',
    'total amount',
    'total payable',
    'amount due',
    'total due',
    'balance due',
    'net total',
    'nett total',
    'total sales',
    'jumlah bersih',
    'total incl',
    'total (rm)',
    'total rm',
  ];

  static const _weakTotal = ['total', 'jumlah', 'amount', 'amaun', 'nett', 'net amt', 'to pay', 'payable'];

  /// Words that mean a number is not the total, even next to "total".
  static const _notTotal = [
    'subtotal',
    'sub total',
    'sub-total',
    'qty',
    'quantity',
    'kuantiti',
    'item',
    'change',
    'baki',
    'tendered',
    'cash',
    'tunai',
    'rounding',
    'pembundaran',
    'discount',
    'diskaun',
    'saving',
    'jimat',
    'point',
    'mata ganjaran',
    'excl',
    'before',
  ];

  static const _taxWords = ['sst', 'gst', 'tax', 'cukai', 'service charge', 'caj perkhidmatan'];

  static int? _total(List<OcrLine> lines, Currency currency) {
    final maxSen = currency.maxSen;
    int? best;
    var bestScore = 0;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lower = line.text.toLowerCase();
      var score = 0;
      if (_strongTotal.any(lower.contains)) {
        score = 3;
      } else if (_weakTotal.any((w) => RegExp('\\b${RegExp.escape(w)}\\b').hasMatch(lower))) {
        score = 2;
      }
      if (score == 0) continue;
      if (_notTotal.any(lower.contains)) continue;
      // "Total SST 1.20" is tax; "Total incl. SST" is the total.
      if (_taxWords.any(lower.contains) && !lower.contains('incl') && !lower.contains('termasuk')) continue;

      final amounts = [
        ..._amounts(line.text, currency),
        // The amount is often a separate line on the same row, to the right.
        for (final other in lines)
          if (!identical(other, line) && _sameRow(line, other) && other.left >= line.left)
            ..._amounts(other.text, currency),
      ].where((a) => a > 0 && a <= maxSen).toList();
      // Or alone on the next line.
      if (amounts.isEmpty && i + 1 < lines.length && !lines[i + 1].hasBox) {
        amounts.addAll(_amounts(lines[i + 1].text, currency).where((a) => a > 0 && a <= maxSen));
      }
      if (amounts.isEmpty) continue;
      final amount = amounts.last;
      if (score > bestScore || (score == bestScore && amount > best!)) {
        best = amount;
        bestScore = score;
      }
    }
    if (best != null) return best;

    // No "total" anywhere: the largest amount that is not cash or change.
    var largest = 0;
    for (final line in lines) {
      final lower = line.text.toLowerCase();
      if (_notTotal.any(lower.contains) || _taxWords.any(lower.contains)) continue;
      for (final a in _amounts(line.text, currency)) {
        if (a <= maxSen && a > largest) largest = a;
      }
    }
    return largest == 0 ? null : largest;
  }

  static bool _sameRow(OcrLine a, OcrLine b) {
    if (!a.hasBox || !b.hasBox) return false;
    final tolerance = (a.height < b.height ? a.height : b.height) * 0.6;
    return (a.centerY - b.centerY).abs() <= tolerance;
  }

  static final _number = RegExp(r'(?<![\d])\d[\d,. ]*\d(?![\d])|(?<![\d])\d(?![\d])');

  /// Money amounts in [text], in sen. With decimals: `23.50`, `1,234.50`,
  /// `RM23,50`. Without (rupiah, yen…): `15.000`, `15,000`, `15000`.
  static List<int> _amounts(String text, Currency currency) {
    final result = <int>[];
    // Times, dates and percentages are not money.
    final stripped = text
        .replaceAll(RegExp(r'\d{1,2}:\d{2}(:\d{2})?'), ' ')
        .replaceAll(RegExp(r'\d{1,4}[/\-]\d{1,2}[/\-]\d{1,4}'), ' ')
        .replaceAll(RegExp(r'\d+(\.\d+)?\s*%'), ' ');
    for (final m in _number.allMatches(stripped)) {
      final raw = m.group(0)!.trim().replaceAll(' ', '');
      if (raw.isEmpty) continue;
      if (currency.hasDecimals) {
        final d = RegExp(r'^(\d{1,3}(?:[,.]\d{3})*|\d+)[.,](\d{2})$').firstMatch(raw);
        if (d == null) continue;
        final whole = int.tryParse(d.group(1)!.replaceAll(RegExp('[,.]'), ''));
        if (whole == null) continue;
        result.add(whole * 100 + int.parse(d.group(2)!));
      } else {
        final g = RegExp(r'^(\d{1,3}(?:[,.]\d{3})+|\d+)(?:[.,]00)?$').firstMatch(raw);
        if (g == null) continue;
        final whole = int.tryParse(g.group(1)!.replaceAll(RegExp('[,.]'), ''));
        if (whole == null || whole == 0) continue;
        // A bare short number (a quantity, a table) is not a price.
        if (!g.group(1)!.contains(RegExp('[,.]')) && whole < 100) continue;
        result.add(whole * 100);
      }
    }
    return result;
  }

  // ----------------------------------------------------------------- date

  static const _months = {
    'jan': 1,
    'january': 1,
    'januari': 1,
    'feb': 2,
    'february': 2,
    'februari': 2,
    'mar': 3,
    'march': 3,
    'mac': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'mei': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'julai': 7,
    'aug': 8,
    'august': 8,
    'ogo': 8,
    'ogos': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'okt': 10,
    'oktober': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
    'dis': 12,
    'disember': 12,
  };

  static DateTime? _date(List<OcrLine> lines, DateTime today) {
    final latest = DateTime(today.year, today.month, today.day);
    final earliest = DateTime(today.year - 5, today.month, today.day);
    DateTime? first;
    for (final line in lines) {
      final lower = line.text.toLowerCase();
      for (final d in _datesIn(lower)) {
        if (d.isAfter(latest) || d.isBefore(earliest)) continue;
        if (lower.contains('date') || lower.contains('tarikh')) return d;
        first ??= d;
      }
    }
    return first;
  }

  static Iterable<DateTime> _datesIn(String text) sync* {
    for (final m in RegExp(r'(?<!\d)(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})(?!\d)').allMatches(text)) {
      final d = _valid(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
      if (d != null) yield d;
    }
    for (final m in RegExp(r'(?<!\d)(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{4}|\d{2})(?!\d)').allMatches(text)) {
      var a = int.parse(m.group(1)!);
      var b = int.parse(m.group(2)!);
      final y = _year(m.group(3)!);
      // Day first, as in Malaysia, unless that cannot be a date.
      if (b > 12 && a <= 12) (a, b) = (b, a);
      final d = _valid(y, b, a);
      if (d != null) yield d;
    }
    for (final m in RegExp(
      r'(?<!\d)(\d{1,2})[\s\-/.]*([a-z]{3,9})[\s\-/.,]*(\d{4}|\d{2})(?!\d)',
    ).allMatches(text)) {
      final month = _months[m.group(2)!];
      if (month == null) continue;
      final d = _valid(_year(m.group(3)!), month, int.parse(m.group(1)!));
      if (d != null) yield d;
    }
  }

  static int _year(String y) => y.length == 2 ? 2000 + int.parse(y) : int.parse(y);

  static DateTime? _valid(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final date = DateTime(y, m, d);
    return date.month == m && date.day == d ? date : null;
  }

  // ------------------------------------------------------------- merchant

  static const _notMerchant = [
    'receipt',
    'resit',
    'invoice',
    'invois',
    'tax',
    'cukai',
    'tel',
    'fax',
    'phone',
    'gst',
    'sst',
    'reg',
    'date',
    'tarikh',
    'cashier',
    'juruwang',
    'www',
    'http',
    '@',
    'welcome',
    'selamat',
    'thank',
    'terima kasih',
    'jalan',
    'jln',
    'lot ',
    'taman',
    'counter',
    'order',
    'table',
    'meja',
    'no.',
    'no:',
    'copy',
    'salinan',
  ];

  static String? _merchant(List<OcrLine> lines) {
    for (final line in lines.take(6)) {
      final text = line.text.trim();
      final lower = text.toLowerCase();
      if (_notMerchant.any(lower.contains)) continue;
      final letters = RegExp(r'[A-Za-z]').allMatches(text).length;
      final digits = RegExp(r'\d').allMatches(text).length;
      if (letters < 3 || digits * 2 > letters) continue;
      var name = text
          // Company numbers: "(123456-X)", "(201901000005)".
          .replaceAll(RegExp(r'\(?\s*\d[\d\- ]*[A-Za-z]?\s*\)'), ' ')
          .replaceAll(
            RegExp(r'\b(sdn\.?\s*bhd|bhd|berhad|plc|pte\.?\s*ltd|ltd)\.?', caseSensitive: false),
            ' ',
          )
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(RegExp(r'[\s,.\-]+$'), '')
          .trim();
      if (RegExp(r'[A-Za-z]').allMatches(name).length < 3) continue;
      if (name == name.toUpperCase()) name = _titleCase(name);
      return name.length > 40 ? name.substring(0, 40).trim() : name;
    }
    return null;
  }

  static String _titleCase(String s) => s
      .toLowerCase()
      .split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}
