import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../../../core/money/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../transactions/domain/money_transaction.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../../wallets/presentation/wallet_visuals.dart';

/// Builds a spreadsheet-friendly CSV of [transactions], oldest first.
///
/// Dates are `yyyy-MM-dd`, times `HH:mm`, amounts are plain signed numbers
/// (expenses negative) in the app currency, so sums work in any
/// spreadsheet. Text is always quoted, and text that a spreadsheet could
/// run as a formula is prefixed with an apostrophe.
abstract final class CsvExport {
  static String build(List<MoneyTransaction> transactions, AppLocalizations l10n) {
    final date = DateFormat('yyyy-MM-dd');
    final time = DateFormat('HH:mm');
    final rows = <String>[
      [
        l10n.exportColDate,
        l10n.exportColTime,
        l10n.exportColType,
        l10n.exportColCategory,
        l10n.exportColWallet,
        l10n.exportColAmount,
        l10n.exportColCurrency,
        l10n.exportColNote,
      ].map(_text).join(','),
    ];
    final ordered = [...transactions]
      ..sort((a, b) {
        final byTime = a.occurredAt.compareTo(b.occurredAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    for (final t in ordered) {
      final isIncome = t.type == TransactionType.income;
      rows.add(
        [
          date.format(t.occurredAt),
          time.format(t.occurredAt),
          _text(isIncome ? l10n.income : l10n.expense),
          _text(t.category.label(l10n)),
          _text(t.wallet.label(l10n)),
          plainAmount(t.signedSen),
          Money.currencyCode,
          _text(t.note ?? ''),
        ].join(','),
      );
    }
    return '${rows.join('\r\n')}\r\n';
  }

  /// UTF-8 with a byte order mark, so spreadsheet apps read Malay and other
  /// non-English text correctly.
  static Uint8List encode(String csv) => Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csv)]);

  /// `-1234.50`, or `-1235` in a currency without decimals. No grouping and
  /// no symbol.
  static String plainAmount(int sen) {
    final negative = sen < 0;
    final abs = sen.abs();
    final body = Money.currency.hasDecimals
        ? '${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}'
        : '${(abs + 50) ~/ 100}';
    return negative && body.replaceAll(RegExp('[0.]'), '').isNotEmpty ? '-$body' : body;
  }

  static String _text(String value) {
    var v = value;
    if (v.isNotEmpty && '=+-@\t\r'.contains(v[0])) v = "'$v";
    return '"${v.replaceAll('"', '""')}"';
  }
}
