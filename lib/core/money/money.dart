import 'currency.dart';
import 'number_style.dart';

/// Money helpers for MyBudgetly.
///
/// All monetary values are stored and calculated as **integer sen**:
/// hundredths of the major unit of the chosen [currency] (1 RM = 100 sen).
/// Doubles are never used for money, which avoids floating-point rounding
/// errors (e.g. 0.1 + 0.2 != 0.3).
abstract final class Money {
  /// The app's currency, applied from settings when they load or change
  /// (`SettingsController`). Defaults to ringgit.
  static Currency currency = Currency.myr;

  /// Separators and grouping for display, from the country or the user's choice
  /// (`SettingsController`). Input fields always take plain digits with `.` or `,` as the decimal mark.
  static NumberStyle style = NumberStyle.standard;

  /// Writes the symbol after the amount ("1.234,56 €"), as in the country whose currency this is.
  static bool symbolAfter = false;

  /// Back to ringgit and the standard style (for tests).
  static void reset() {
    currency = Currency.myr;
    style = NumberStyle.standard;
    symbolAfter = false;
  }

  /// Largest amount accepted for a single entry, e.g. RM 999,999,999.99.
  static int get maxSen => currency.maxSen;

  static String get currencyCode => currency.code;
  static String get symbol => currency.symbol;

  /// Shown instead of an amount when balances are hidden.
  static String get hidden => _withSymbol('•••••');

  /// Smallest amount that can be entered: 1 sen, or 100 for currencies
  /// without decimals.
  static int get unitSen => currency.hasDecimals ? 1 : 100;

  /// Rounds [sen] up to an amount that can be entered and shown exactly.
  static int roundUpToUnit(int sen) {
    final unit = unitSen;
    if (unit == 1 || sen <= 0) return sen;
    return (sen + unit - 1) ~/ unit * unit;
  }

  /// Parses user input such as `12`, `12.5`, `1,234.56` or `.75` into sen.
  ///
  /// Returns `null` when the input is empty, malformed, negative, has more
  /// decimal places than the currency allows, or exceeds [maxSen]. Parsing is
  /// done on the digit characters directly, never through `double`.
  static int? parseToSen(String input) {
    final cleaned = input.trim().replaceAll(',', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d*)(?:\.(\d{0,2}))?$').firstMatch(cleaned);
    if (match == null) return null;
    final wholePart = match.group(1) ?? '';
    final fractionPart = match.group(2);
    if (!currency.hasDecimals && fractionPart != null) return null;
    final fraction = fractionPart ?? '';
    if (wholePart.isEmpty && fraction.isEmpty) return null;
    // Guard against absurdly long input before parsing.
    final wholeDigits = wholePart.replaceFirst(RegExp(r'^0+'), '');
    if (wholeDigits.length > currency.maxWholeDigits) return null;
    final whole = wholeDigits.isEmpty ? 0 : int.parse(wholeDigits);
    final sen = whole * 100 + int.parse(fraction.padRight(2, '0'));
    if (sen > maxSen) return null;
    return sen;
  }

  /// Formats [sen] as `RM 1,234.56` (or `Rp 1.234`, `1.234,56 €`, `₹12,34,567.00`), in [style].
  ///
  /// With [showPlusSign], positive values are prefixed with `+`.
  /// Negative values are always shown as `-RM 12.00`. Currencies without
  /// decimals round to the nearest whole unit for display.
  static String format(int sen, {bool withSymbol = true, bool showPlusSign = false}) {
    final negative = sen < 0;
    final abs = sen.abs();
    final String body;
    if (currency.hasDecimals) {
      final fraction = (abs % 100).toString().padLeft(2, '0');
      body = '${style.groupDigits(abs ~/ 100)}${style.decimal}$fraction';
    } else {
      body = style.groupDigits((abs + 50) ~/ 100);
    }
    final withCurrency = withSymbol ? _withSymbol(body) : body;
    final isZero = currency.hasDecimals ? abs == 0 : (abs + 50) ~/ 100 == 0;
    if (negative && !isZero) return '-$withCurrency';
    if (showPlusSign && sen > 0 && !isZero) return '+$withCurrency';
    return withCurrency;
  }

  /// Short form for chart axes, e.g. `RM 950`, `RM 1.2K`, `RM 3.4M`, `Rp 1.5B`.
  static String formatCompact(int sen) {
    final negative = sen < 0;
    final whole = sen.abs() ~/ 100;
    String body;
    if (whole >= 1000000000) {
      body = '${_oneDecimal(whole, 1000000000)}B';
    } else if (whole >= 1000000) {
      body = '${_oneDecimal(whole, 1000000)}M';
    } else if (whole >= 1000) {
      body = '${_oneDecimal(whole, 1000)}K';
    } else {
      body = '$whole';
    }
    return '${negative ? '-' : ''}${_withSymbol(body)}';
  }

  /// Converts sen to the plain editable text used in input fields, e.g. `1234.50`.
  static String toInputText(int sen) {
    if (!currency.hasDecimals) return '${(sen + 50) ~/ 100}';
    final whole = sen ~/ 100;
    final fraction = sen % 100;
    return fraction == 0 ? '$whole' : '$whole.${fraction.toString().padLeft(2, '0')}';
  }

  /// [value] with the current [style]'s thousands separators.
  static String groupThousands(int value) => style.groupDigits(value);

  static String _withSymbol(String body) {
    if (symbolAfter) return '$body\u00A0$symbol';
    return currency.spaced ? '$symbol $body' : '$symbol$body';
  }

  // Integer-only one-decimal formatting (truncates, never rounds up).
  static String _oneDecimal(int value, int unit) {
    final whole = value ~/ unit;
    final tenth = (value % unit) * 10 ~/ unit;
    return tenth == 0 ? '$whole' : '$whole${style.decimal}$tenth';
  }
}
