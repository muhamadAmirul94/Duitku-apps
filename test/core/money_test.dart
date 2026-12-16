import 'package:mybudgetly/core/money/currency.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/core/money/rate.dart';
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

  group('every currency (pre-launch audit)', () {
    tearDown(() => Money.currency = Currency.myr);

    test('input text and parsing round-trip for typical and extreme amounts', () {
      for (final c in Currency.all) {
        Money.currency = c;
        final unit = Money.unitSen;
        for (final sen in [0, unit, 5 * unit, 1234 * unit, 123456 * unit, c.maxSen]) {
          final v = sen ~/ unit * unit;
          expect(Money.parseToSen(Money.toInputText(v)), v, reason: '${c.code} $v');
        }
        expect(Money.parseToSen(Money.toInputText(c.maxSen)), c.maxSen, reason: c.code);
        // One more digit than allowed is refused, never wrapped.
        expect(Money.parseToSen('1${'0' * c.maxWholeDigits}'), isNull, reason: c.code);
        if (c.hasDecimals) {
          expect(Money.parseToSen('0.01'), 1, reason: c.code);
        } else {
          expect(Money.parseToSen('0.01'), isNull, reason: c.code);
          expect(Money.maxSen % 100, 0, reason: c.code);
        }
      }
    });

    test('format shows exactly what was stored, with the symbol, for both signs', () {
      for (final c in Currency.all) {
        Money.currency = c;
        final sen = c.hasDecimals ? 123456789 : 123456700;
        final text = Money.format(sen);
        expect(text, contains(c.symbol), reason: c.code);
        expect(text, contains(c.hasDecimals ? '1,234,567.89' : '1,234,567'), reason: c.code);
        expect(Money.format(-sen), '-$text', reason: c.code);
        expect(Money.format(0), isNot(startsWith('-')), reason: c.code);
      }
    });

    test('rounding up to the unit never asks for less than the exact amount', () {
      for (final c in Currency.all) {
        Money.currency = c;
        for (final sen in [1, 49, 50, 99, 100, 101, 12345]) {
          final r = Money.roundUpToUnit(sen);
          expect(r >= sen && r - sen < Money.unitSen, isTrue, reason: '${c.code} $sen');
          expect(r % Money.unitSen, 0, reason: '${c.code} $sen');
        }
      }
    });

    test('a year of maximum entries sums without overflow', () {
      for (final c in Currency.all) {
        // 100 maximum entries a day for a year stays far inside 64-bit integers.
        final total = BigInt.from(c.maxSen) * BigInt.from(100 * 366);
        expect(total < BigInt.parse('9223372036854775807'), isTrue, reason: c.code);
      }
    });
  });

  group('Rate', () {
    tearDown(() => Money.currency = Currency.myr);

    test('parses percentages to basis points', () {
      expect(Rate.parseBp('3.5'), 350);
      expect(Rate.parseBp('3.25'), 325);
      expect(Rate.parseBp('12'), 1200);
      expect(Rate.parseBp('.75'), 75);
      expect(Rate.parseBp('0'), 0);
      expect(Rate.parseBp('100'), 10000);
      for (final bad in ['', '.', 'abc', '1.234', '-1', '1000', '3.5%']) {
        expect(Rate.parseBp(bad), isNull, reason: bad);
      }
    });

    test('keeps decimals whatever the currency', () {
      for (final c in Currency.all) {
        Money.currency = c;
        expect(Rate.parseBp('3.5'), 350, reason: c.code);
        expect(Rate.toInputText(350), '3.5', reason: c.code);
        expect(Rate.format(325), '3.25%', reason: c.code);
      }
    });

    test('input text round-trips', () {
      for (final bp in [0, 1, 5, 10, 50, 99, 100, 350, 1205, 10000]) {
        expect(Rate.parseBp(Rate.toInputText(bp)), bp, reason: '$bp');
      }
      expect(Rate.toInputText(1200), '12');
      expect(Rate.format(5), '0.05%');
    });
  });
}
