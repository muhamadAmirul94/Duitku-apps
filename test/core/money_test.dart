import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money.parseToSen', () {
    test('parses whole ringgit, decimals and grouping', () {
      expect(Money.parseToSen('12'), 1200);
      expect(Money.parseToSen('12.5'), 1250);
      expect(Money.parseToSen('12.05'), 1205);
      expect(Money.parseToSen('.75'), 75);
      expect(Money.parseToSen('1,234.56'), 123456);
      expect(Money.parseToSen(' 0.01 '), 1);
      expect(Money.parseToSen('0'), 0);
      expect(Money.parseToSen('007.10'), 710);
    });

    test('is exact where floating point is not', () {
      // 0.1 + 0.2 in double is 0.30000000000000004.
      expect(Money.parseToSen('0.1')! + Money.parseToSen('0.2')!, Money.parseToSen('0.3'));
      // 1.15 * 100 in double is 114.99999999999999.
      expect(Money.parseToSen('1.15'), 115);
      expect(Money.parseToSen('4.35'), 435);
    });

    test('rejects invalid input', () {
      for (final bad in ['', ' ', '.', 'abc', '1.234', '-5', '1.2.3', '12a', '+5']) {
        expect(Money.parseToSen(bad), isNull, reason: bad);
      }
    });

    test('enforces the maximum amount', () {
      expect(Money.parseToSen('999999999.99'), Money.maxSen);
      expect(Money.parseToSen('1000000000'), isNull);
      expect(Money.parseToSen('99999999999999999999'), isNull);
    });
  });

  group('Money.format', () {
    test('formats with symbol and thousands separators', () {
      expect(Money.format(0), 'RM 0.00');
      expect(Money.format(5), 'RM 0.05');
      expect(Money.format(123456), 'RM 1,234.56');
      expect(Money.format(100000000), 'RM 1,000,000.00');
      expect(Money.format(Money.maxSen), 'RM 999,999,999.99');
    });

    test('handles signs', () {
      expect(Money.format(-1250), '-RM 12.50');
      expect(Money.format(1250, showPlusSign: true), '+RM 12.50');
      expect(Money.format(0, showPlusSign: true), 'RM 0.00');
      expect(Money.format(1250, withSymbol: false), '12.50');
    });

    test('compact format', () {
      expect(Money.formatCompact(95000), 'RM 950');
      expect(Money.formatCompact(125000), 'RM 1.2K');
      expect(Money.formatCompact(100000), 'RM 1K');
      expect(Money.formatCompact(340000000), 'RM 3.4M');
      expect(Money.formatCompact(-125000), '-RM 1.2K');
    });

    test('toInputText round-trips', () {
      for (final sen in [1, 10, 100, 1250, 123456, Money.maxSen]) {
        expect(Money.parseToSen(Money.toInputText(sen)), sen);
      }
      expect(Money.toInputText(1200), '12');
      expect(Money.toInputText(1205), '12.05');
    });
  });

  group('other currencies', () {
    tearDown(() => Money.currency = Currency.myr);

    test('unknown or missing codes fall back to ringgit', () {
      expect(Currency.fromCode(null), Currency.myr);
      expect(Currency.fromCode('XYZ'), Currency.myr);
      expect(Currency.fromCode('SGD').symbol, r'S$');
      expect(Currency.all.map((c) => c.code).toSet(), hasLength(Currency.all.length));
    });

    test('sign-like symbols sit next to the amount, letters get a space', () {
      Money.currency = Currency.fromCode('USD');
      expect(Money.format(123456), r'$1,234.56');
      expect(Money.format(-1250), r'-$12.50');
      Money.currency = Currency.fromCode('SGD');
      expect(Money.format(1250, showPlusSign: true), r'+S$12.50');
      Money.currency = Currency.fromCode('CHF');
      expect(Money.format(1250), 'CHF 12.50');
      expect(Money.formatCompact(125000), 'CHF 1.2K');
    });

    test('currencies without decimals take and show whole amounts', () {
      Money.currency = Currency.fromCode('IDR');
      expect(Money.parseToSen('15000'), 1500000);
      expect(Money.parseToSen('1,500,000'), 150000000);
      expect(Money.parseToSen('15000.50'), isNull);
      expect(Money.parseToSen('15000.'), isNull);
      expect(Money.format(150000000), 'Rp 1,500,000');
      // Computed values that are not whole units round for display.
      expect(Money.format(1549), 'Rp 15');
      expect(Money.format(1550), 'Rp 16');
      expect(Money.format(-49), 'Rp 0');
      expect(Money.toInputText(1500000), '15000');
      expect(Money.unitSen, 100);
      expect(Money.roundUpToUnit(1501), 1600);
      expect(Money.roundUpToUnit(1500), 1500);
      expect(Money.formatCompact(250000000000), 'Rp 2.5B');
    });

    test('small-unit currencies allow larger amounts, still within 64-bit sums', () {
      Money.currency = Currency.fromCode('VND');
      expect(Money.maxSen, 9999999999900);
      expect(Money.parseToSen('99999999999'), Money.maxSen);
      expect(Money.parseToSen('100000000000'), isNull);
      Money.currency = Currency.fromCode('JPY');
      expect(Money.format(Money.maxSen), '¥99,999,999,999');
      Money.currency = Currency.fromCode('EUR');
      expect(Money.maxSen, 99999999999);
      expect(Money.roundUpToUnit(1501), 1501);
    });
  });
}
