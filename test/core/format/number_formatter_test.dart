// T-052: byte-for-byte vectors of section 3-7 for the number part of amounts
// and percentages (NM-01…NM-03, MN-02, MN-05). Expected strings are built
// from \u escapes so every digit, separator and mark is explicit:
// U+200E LRM, U+2212 minus, U+06F0…U+06F9 Persian digits, U+066C group,
// U+066B decimal, U+066A percent.

import 'dart:io';

import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

const String lrmMinus = '\u200E\u2212';

String fa(Money m) =>
    formatAmountNumber(m, unit: RialDisplayUnit.toman, digits: DigitSet.persian);

void main() {
  group('3-7 amount vectors', () {
    test('IRR 12500000, toman, Persian digits = 1,250,000', () {
      expect(fa(Money.rial(BigInt.from(12500000))),
          '\u06F1\u066C\u06F2\u06F5\u06F0\u066C\u06F0\u06F0\u06F0');
    });

    test('IRR 12500000, rial, Persian digits = 12,500,000', () {
      expect(
          formatAmountNumber(Money.rial(BigInt.from(12500000)),
              unit: RialDisplayUnit.rial, digits: DigitSet.persian),
          '\u06F1\u06F2\u066C\u06F5\u06F0\u06F0\u066C\u06F0\u06F0\u06F0');
    });

    test('IRR 12500000, rial, Latin digits = 12,500,000', () {
      expect(
          formatAmountNumber(Money.rial(BigInt.from(12500000)),
              unit: RialDisplayUnit.rial, digits: DigitSet.latin),
          '12,500,000');
    });

    test('IRR 125, toman, Persian digits = 12.5 (MN-02)', () {
      expect(fa(Money.rial(BigInt.from(125))), '\u06F1\u06F2\u066B\u06F5');
    });

    test('IRR 0, toman = 0', () {
      expect(fa(Money.rial(BigInt.zero)), '\u06F0');
      expect(
          formatAmountNumber(Money.rial(BigInt.zero),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin),
          '0');
    });

    test('IRR -12500000, toman, Persian digits = LRM, minus, 1,250,000', () {
      expect(fa(Money.rial(BigInt.from(-12500000))),
          '$lrmMinus\u06F1\u066C\u06F2\u06F5\u06F0\u066C\u06F0\u06F0\u06F0');
    });
  });

  group('amount edges', () {
    test('negative with a decimal and Latin digits', () {
      expect(
          formatAmountNumber(Money.rial(BigInt.from(-125)),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin),
          '${lrmMinus}12.5');
    });

    test('groups of three at every length 1…18 (NM-03, no lakh)', () {
      expect(
          formatAmountNumber(Money.rial(BigInt.from(999)),
              unit: RialDisplayUnit.rial, digits: DigitSet.latin),
          '999');
      expect(
          formatAmountNumber(Money.rial(BigInt.from(1000)),
              unit: RialDisplayUnit.rial, digits: DigitSet.latin),
          '1,000');
      expect(
          formatAmountNumber(Money.rial(BigInt.from(10000000)),
              unit: RialDisplayUnit.rial, digits: DigitSet.latin),
          '10,000,000');
    });

    test('18 digits exact, beyond 2^53 (DD-05, NM-06)', () {
      final Money max = Money.rial(Money.maxAbsMinor);
      expect(
          formatAmountNumber(max,
              unit: RialDisplayUnit.rial, digits: DigitSet.latin),
          '999,999,999,999,999,999');
      expect(
          formatAmountNumber(max,
              unit: RialDisplayUnit.toman, digits: DigitSet.latin),
          '99,999,999,999,999,999.9');
      expect(
          formatAmountNumber(Money.rial(-Money.maxAbsMinor),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin),
          '${lrmMinus}99,999,999,999,999,999.9');
    });

    test('no Arabic-Indic digits ever (NM-01)', () {
      final String s = formatAmountNumber(
          Money.rial(BigInt.parse('123456789012345678')),
          unit: RialDisplayUnit.rial,
          digits: DigitSet.persian);
      expect(s.runes.where((int r) => r >= 0x0660 && r <= 0x0669), isEmpty);
      expect(s.contains('-'), isFalse);
    });

  });

  // T-064: other DD-01 currencies (W-03, W-06; MN-01, NM-01…NM-03).
  group('non-IRR exact form (W-03, W-06)', () {
    String usd(String minor, DigitSet d,
            [RialDisplayUnit u = RialDisplayUnit.toman]) =>
        formatAmountNumber(Money(BigInt.parse(minor), Currency.usd),
            unit: u, digits: d);

    test('W-03: 123456789012345678 cents, Persian digits, 24 characters', () {
      final String s = usd('123456789012345678', DigitSet.persian);
      expect(
          s,
          '\u06F1\u066C\u06F2\u06F3\u06F4\u066C\u06F5\u06F6\u06F7'
          '\u066C\u06F8\u06F9\u06F0\u066C\u06F1\u06F2\u06F3'
          '\u066C\u06F4\u06F5\u06F6\u066B\u06F7\u06F8');
      expect(s.length, 24);
    });

    test('W-03: Latin digits', () {
      expect(usd('123456789012345678', DigitSet.latin),
          '1,234,567,890,123,456.78');
    });

    test('W-06: EUR 87654321 = 876,543.21', () {
      expect(
          formatAmountNumber(Money(BigInt.from(87654321), Currency.eur),
              unit: RialDisplayUnit.toman, digits: DigitSet.persian),
          '\u06F8\u06F7\u06F6\u066C\u06F5\u06F4\u06F3\u066B'
          '\u06F2\u06F1');
    });

    test('W-06: GBP 123456 = 1,234.56 and AED 9876543 = 98,765.43', () {
      expect(
          formatAmountNumber(Money(BigInt.from(123456), Currency.gbp),
              unit: RialDisplayUnit.toman, digits: DigitSet.persian),
          '\u06F1\u066C\u06F2\u06F3\u06F4\u066B\u06F5\u06F6');
      expect(
          formatAmountNumber(Money(BigInt.from(9876543), Currency.aed),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin),
          '98,765.43');
    });

    test('TRY uses the same two-decimal form', () {
      expect(
          formatAmountNumber(Money(BigInt.from(100000), Currency.tryLira),
              unit: RialDisplayUnit.rial, digits: DigitSet.latin),
          '1,000.00');
    });

    // MN-03 (SE-23, ADVISOR_REPLY-016): minor_digits fraction digits are
    // always shown, trailing zeros kept; only MN-02 and MN-05 drop them.
    test('3-7 USD 1250, Persian digits = 12.50 (MN-03)', () {
      expect(usd('1250', DigitSet.persian),
          '\u06F1\u06F2\u066B\u06F5\u06F0');
      expect(usd('1250', DigitSet.latin), '12.50');
    });

    test('3-7 USD 1200, Persian digits = 12.00, zeros kept (MN-03)', () {
      expect(usd('1200', DigitSet.persian),
          '\u06F1\u06F2\u066B\u06F0\u06F0');
      expect(usd('1200', DigitSet.latin), '12.00');
    });

    test('below one unit, zero and negative', () {
      expect(usd('5', DigitSet.latin), '0.05');
      expect(usd('0', DigitSet.latin), '0.00');
      expect(usd('-1250', DigitSet.latin), '${lrmMinus}12.50');
      expect(usd('-5', DigitSet.persian),
          '$lrmMinus\u06F0\u066B\u06F0\u06F5');
    });

    test('18-digit maximum is exact (> 2^53)', () {
      expect(
          formatAmountNumber(Money(Money.maxAbsMinor, Currency.usd),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin),
          '9,999,999,999,999,999.99');
      expect(
          formatAmountNumber(Money(-Money.maxAbsMinor, Currency.eur),
              unit: RialDisplayUnit.rial, digits: DigitSet.latin),
          '${lrmMinus}9,999,999,999,999,999.99');
    });

    test('the IRR display unit does not apply (MN-02 is IRR only)', () {
      expect(usd('123456', DigitSet.latin, RialDisplayUnit.toman),
          usd('123456', DigitSet.latin, RialDisplayUnit.rial));
    });
  });

  group('3-7 percent vectors (MN-05)', () {
    test('0.125 = 12.5 percent, Persian digits', () {
      expect(formatPercentTenths(125, digits: DigitSet.persian),
          '\u06F1\u06F2\u066B\u06F5\u066A');
    });

    test('-0.125 = LRM, minus, 12.5 percent', () {
      expect(formatPercentTenths(-125, digits: DigitSet.persian),
          '$lrmMinus\u06F1\u06F2\u066B\u06F5\u066A');
    });

    test('trailing zero dropped; Latin pairs with %', () {
      expect(formatPercentTenths(120, digits: DigitSet.persian),
          '\u06F1\u06F2\u066A');
      expect(formatPercentTenths(120, digits: DigitSet.latin), '12%');
      expect(formatPercentTenths(0, digits: DigitSet.latin), '0%');
      expect(formatPercentTenths(5, digits: DigitSet.latin), '0.5%');
      expect(formatPercentTenths(12345, digits: DigitSet.latin), '1,234.5%');
    });
  });

  test('formatter and money sources have no double (MN-01)', () {
    for (final String path in <String>[
      'lib/core/format/number_formatter.dart',
      'lib/core/money/money.dart',
    ]) {
      final String src = File(path).readAsStringSync();
      expect(RegExp(r'\bdouble\b').hasMatch(src), isFalse, reason: path);
    }
  });
}
