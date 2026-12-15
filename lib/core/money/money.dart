/// Money helpers for DuitKu.
///
/// All monetary values are stored and calculated as **integer sen**
/// (1 RM = 100 sen). Doubles are never used for money, which avoids
/// floating-point rounding errors (e.g. 0.1 + 0.2 != 0.3).
abstract final class Money {
  /// Largest amount accepted for a single entry: RM 999,999,999.99.
  static const int maxSen = 99999999999;

  static const String currencyCode = 'MYR';
  static const String symbol = 'RM';

  /// Parses user input such as `12`, `12.5`, `1,234.56` or `.75` into sen.
  ///
  /// Returns `null` when the input is empty, malformed, negative, has more
  /// than two decimal places, or exceeds [maxSen]. Parsing is done on the
  /// digit characters directly, never through `double`.
  static int? parseToSen(String input) {
    final cleaned = input.trim().replaceAll(',', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d*)(?:\.(\d{0,2}))?$').firstMatch(cleaned);
    if (match == null) return null;
    final wholePart = match.group(1) ?? '';
    final fractionPart = match.group(2) ?? '';
    if (wholePart.isEmpty && fractionPart.isEmpty) return null;
    // Guard against absurdly long input before parsing.
    final wholeDigits = wholePart.replaceFirst(RegExp(r'^0+'), '');
    if (wholeDigits.length > 9) return null;
    final whole = wholeDigits.isEmpty ? 0 : int.parse(wholeDigits);
    final fraction = int.parse(fractionPart.padRight(2, '0'));
    final sen = whole * 100 + fraction;
    if (sen > maxSen) return null;
    return sen;
  }

  /// Formats [sen] as `RM 1,234.56`.
  ///
  /// With [showPlusSign], positive values are prefixed with `+`.
  /// Negative values are always shown as `-RM 12.00`.
  static String format(int sen, {bool withSymbol = true, bool showPlusSign = false}) {
    final negative = sen < 0;
    final abs = sen.abs();
    final whole = abs ~/ 100;
    final fraction = (abs % 100).toString().padLeft(2, '0');
    final body = '${groupThousands(whole)}.$fraction';
    final withCurrency = withSymbol ? '$symbol $body' : body;
    if (negative) return '-$withCurrency';
    if (showPlusSign && sen > 0) return '+$withCurrency';
    return withCurrency;
  }

  /// Short form for chart axes, e.g. `RM 950`, `RM 1.2K`, `RM 3.4M`.
  static String formatCompact(int sen) {
    final negative = sen < 0;
    final ringgit = sen.abs() ~/ 100;
    String body;
    if (ringgit >= 1000000) {
      body = '${_oneDecimal(ringgit, 1000000)}M';
    } else if (ringgit >= 1000) {
      body = '${_oneDecimal(ringgit, 1000)}K';
    } else {
      body = '$ringgit';
    }
    return '${negative ? '-' : ''}$symbol $body';
  }

  /// Converts sen to the plain editable text used in input fields, e.g. `1234.50`.
  static String toInputText(int sen) {
    final whole = sen ~/ 100;
    final fraction = sen % 100;
    return fraction == 0 ? '$whole' : '$whole.${fraction.toString().padLeft(2, '0')}';
  }

  static String groupThousands(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  // Integer-only one-decimal formatting (truncates, never rounds up).
  static String _oneDecimal(int value, int unit) {
    final whole = value ~/ unit;
    final tenth = (value % unit) * 10 ~/ unit;
    return tenth == 0 ? '$whole' : '$whole.$tenth';
  }
}
