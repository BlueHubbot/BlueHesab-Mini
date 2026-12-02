// T-052: the money value (DATA_MODEL §3: DD-01, AM-01/NM-06 bound).

import 'package:bluehesab_mini/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DD-01 currency table: codes and minor digits', () {
    expect(
        <String, int>{
          for (final Currency c in Currency.values) c.code: c.minorDigits,
        },
        <String, int>{
          'IRR': 0,
          'USD': 2,
          'EUR': 2,
          'GBP': 2,
          'AED': 2,
          'TRY': 2,
        });
    expect(Currency.fromCode('IRR'), Currency.irr);
    expect(Currency.fromCode('XXX'), isNull);
  });

  test('18 digits accepted, 19 rejected (AM-01, NM-06)', () {
    final BigInt max = BigInt.parse('999999999999999999');
    expect(Money.maxAbsMinor, max);
    expect(Money.rial(max).minor, max);
    expect(Money.rial(-max).minor, -max);
    expect(() => Money.rial(max + BigInt.one), throwsArgumentError);
    expect(() => Money.rial(-max - BigInt.one), throwsArgumentError);
  });

  test('value equality on minor and currency', () {
    expect(Money.rial(BigInt.from(10)), Money.rial(BigInt.from(10)));
    expect(Money.rial(BigInt.from(10)) == Money(BigInt.from(10), Currency.usd),
        isFalse);
  });
}
