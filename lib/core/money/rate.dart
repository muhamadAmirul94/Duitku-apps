import 'package:flutter/services.dart';

/// Interest rates as integer basis points (1% = 100 bp), e.g. 3.5% = 350.
///
/// Rates always allow two decimal places, whatever the app currency: they are not money, so
/// they must never go through [Money] (which drops decimals for rupiah, yen, won and dong).
abstract final class Rate {
  /// Parses `3`, `3.5` or `.75` (percent) into basis points. Returns `null` for empty or
  /// malformed input, more than two decimals or more than three whole digits.
  static int? parseBp(String input) {
    final match = RegExp(r'^(\d{0,3})(?:\.(\d{0,2}))?$').firstMatch(input.trim().replaceAll(',', '.'));
    if (match == null) return null;
    final whole = match.group(1)!;
    final fraction = match.group(2) ?? '';
    if (whole.isEmpty && fraction.isEmpty) return null;
    return (whole.isEmpty ? 0 : int.parse(whole)) * 100 + int.parse(fraction.padRight(2, '0'));
  }

  /// Editable text for [bp]: 350 -> `3.5`, 1200 -> `12`, 1205 -> `12.05`.
  static String toInputText(int bp) {
    final whole = bp ~/ 100;
    final fraction = bp % 100;
    if (fraction == 0) return '$whole';
    return '$whole.${fraction.toString().padLeft(2, '0').replaceFirst(RegExp(r'0$'), '')}';
  }

  /// [bp] as a percentage label, e.g. 350 -> `3.5%`.
  static String format(int bp) => '${toInputText(bp)}%';
}

/// Allows a percentage with up to three whole digits and two decimal places.
class RateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll(',', '.');
    if (!RegExp(r'^\d{0,3}(\.\d{0,2})?$').hasMatch(text)) return oldValue;
    return newValue.copyWith(text: text);
  }
}
