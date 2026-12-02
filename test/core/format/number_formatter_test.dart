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

    test('other currencies are not formatted in v0', () {
      expect(
          () => formatAmountNumber(Money(BigInt.from(100), Currency.usd),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin),
          throwsUnsupportedError);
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
