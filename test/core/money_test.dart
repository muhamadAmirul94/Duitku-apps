import 'package:duitku/core/money/money.dart';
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
}
