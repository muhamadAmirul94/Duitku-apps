import 'package:material_ui/material_ui.dart';

/// A currency the user can choose for the whole app.
///
/// Amounts are always stored as integer hundredths of the major unit ("sen"),
/// whatever the currency. Currencies with [decimals] 0 (rupiah, yen, won,
/// dong) only accept and show whole amounts, so their stored values are
/// multiples of 100. Changing the currency relabels amounts; it never converts
/// them.
@immutable
class Currency {
  const Currency(this.code, this.symbol, {this.decimals = 2, this.maxWholeDigits = 9});

  /// ISO 4217 code, stored in settings.
  final String code;
  final String symbol;

  /// 2, or 0 for currencies used without minor units.
  final int decimals;

  /// Longest whole part accepted for one amount: 9 digits (999,999,999.99), or
  /// 11 for currencies with very small units.
  final int maxWholeDigits;

  bool get hasDecimals => decimals > 0;

  /// The largest amount accepted for a single entry, in sen.
  int get maxSen {
    var limit = 1;
    for (var i = 0; i < maxWholeDigits; i++) {
      limit *= 10;
    }
    return hasDecimals ? limit * 100 - 1 : (limit - 1) * 100;
  }

  /// Symbols that end in a letter (RM, Rp, CHF) are followed by a space;
  /// sign-like symbols ($, €, ¥) are not.
  bool get spaced => RegExp(r'[A-Za-z]$').hasMatch(symbol);

  static const myr = Currency('MYR', 'RM');

  /// Ringgit first, then the region, then major world currencies.
  static const all = [
    myr,
    Currency('SGD', 'S\$'),
    Currency('BND', 'B\$'),
    Currency('IDR', 'Rp', decimals: 0, maxWholeDigits: 11),
    Currency('THB', '฿'),
    Currency('PHP', '₱'),
    Currency('VND', '₫', decimals: 0, maxWholeDigits: 11),
    Currency('CNY', 'CN¥'),
    Currency('HKD', 'HK\$'),
    Currency('TWD', 'NT\$'),
    Currency('JPY', '¥', decimals: 0, maxWholeDigits: 11),
    Currency('KRW', '₩', decimals: 0, maxWholeDigits: 11),
    Currency('INR', '₹'),
    Currency('PKR', 'Rs'),
    Currency('BDT', '৳'),
    Currency('SAR', 'SR'),
    Currency('AED', 'AED'),
    Currency('USD', '\$'),
    Currency('EUR', '€'),
    Currency('GBP', '£'),
    Currency('AUD', 'A\$'),
    Currency('NZD', 'NZ\$'),
    Currency('CAD', 'C\$'),
    Currency('CHF', 'CHF'),
  ];

  /// The currency for [code], or ringgit when it is missing or unknown.
  static Currency fromCode(String? code) => all.firstWhere((c) => c.code == code, orElse: () => myr);

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
