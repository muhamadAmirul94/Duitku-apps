import 'package:flutter/services.dart';

import 'money.dart';

/// Allows only digits with an optional decimal point and at most two decimal
/// places (none for currencies without decimals), up to [Money.maxSen].
class AmountInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final currency = Money.currency;
    final text = newValue.text.replaceAll(',', '.');
    final pattern = currency.hasDecimals
        ? RegExp('^\\d{0,${currency.maxWholeDigits}}(\\.\\d{0,2})?\$')
        : RegExp('^\\d{0,${currency.maxWholeDigits}}\$');
    if (!pattern.hasMatch(text)) return oldValue;
    return newValue.copyWith(text: text);
  }
}
