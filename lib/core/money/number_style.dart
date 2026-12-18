/// How numbers are written: the thousands separator, the decimal mark and the grouping.
enum NumberStyle {
  /// 1,234,567.89 (Malaysia, Singapore, UK, US, ...).
  standard('standard', ',', '.'),

  /// 1.234.567,89 (Indonesia, Vietnam, Germany, Spain, ...).
  dotComma('dot_comma', '.', ','),

  /// 1 234 567,89 (France and others). A no-break space keeps the groups together.
  spaceComma('space_comma', '\u00A0', ','),

  /// 1'234'567.89 (Switzerland).
  apostrophe('apostrophe', "'", '.'),

  /// 12,34,567.89 (India, Bangladesh): lakh and crore grouping.
  indian('indian', ',', '.');

  const NumberStyle(this.key, this.group, this.decimal);

  /// Stored in settings.
  final String key;
  final String group;
  final String decimal;

  static NumberStyle? fromKey(String? key) {
    for (final s in values) {
      if (s.key == key) return s;
    }
    return null;
  }

  /// [value] (not negative) with this style's thousands separators.
  String groupDigits(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    if (this == indian && digits.length > 3) {
      // The last three digits, then pairs: 12,34,567.
      final head = digits.substring(0, digits.length - 3);
      for (var i = 0; i < head.length; i++) {
        if (i > 0 && (head.length - i) % 2 == 0) buffer.write(group);
        buffer.write(head[i]);
      }
      buffer
        ..write(group)
        ..write(digits.substring(digits.length - 3));
      return buffer.toString();
    }
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(group);
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// An example amount in this style, e.g. "1,234,567.89".
  String get example => '${groupDigits(1234567)}${decimal}89';
}
