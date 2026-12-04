// T-055: word-bearing amount formatters through the injected words
// (ADVISOR_REPLY-012 Actions 3 and 4): 3-7 compact rows (MN-04), MN-03 unit
// labels (FMX-04 order), CA-05 spokenText. Digits and separators are written
// as \u escapes (U+06F0…U+06F9 digits, U+066C group, U+066B decimal,
// U+200E U+2212 negative sign); words are the spec texts.

import 'package:bluehesab_mini/core/format/amount_words.dart';
import 'package:bluehesab_mini/core/format/formatter_words.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fa_words.dart';

const String lrmMinus = '\u200E\u2212';

final FormatterWords w = faWords();

/// Compact text of a toman amount (rial = toman × 10).
String compactToman(int toman, {DigitSet digits = DigitSet.persian}) =>
    formatCompactNumber(Money.rial(BigInt.from(toman) * BigInt.from(10)),
        unit: RialDisplayUnit.toman, digits: digits, words: w);

void main() {
  group('3-7 compact rows (MN-04)', () {
    test('toman 125000 = 125 thousand toman', () {
      expect(compactToman(125000), '\u06F1\u06F2\u06F5 هزار');
      expect(unitLabel(Currency.irr, unit: RialDisplayUnit.toman, words: w),
          'تومان');
    });

    test('toman 125000000 = 125 million', () {
      expect(compactToman(125000000), '\u06F1\u06F2\u06F5 میلیون');
    });

    test('toman 1200000000 = 1.2 billion', () {
      expect(compactToman(1200000000), '\u06F1\u066B\u06F2 میلیارد');
    });

    test('toman 999 = 999 (no word below 1,000)', () {
      expect(compactToman(999), '\u06F9\u06F9\u06F9');
    });
  });

  group('MN-04 rounding and tiers', () {
    test('half up to one decimal: 1,250 → 1.3 thousand; 1,249 → 1.2', () {
      expect(compactToman(1250), '\u06F1\u066B\u06F3 هزار');
      expect(compactToman(1249), '\u06F1\u066B\u06F2 هزار');
    });

    test('trailing zero dropped: 1,000 → 1 thousand', () {
      expect(compactToman(1000), '\u06F1 هزار');
    });

    test('rounding to 1,000 of a tier moves to the next tier (D0)', () {
      expect(compactToman(999950), '\u06F1 میلیون');
      expect(compactToman(999949), '\u06F9\u06F9\u06F9\u066B\u06F9 هزار');
    });

    test('above a billion stays billion, grouped', () {
      expect(compactToman(1234567000000000),
          '\u06F1\u066C\u06F2\u06F3\u06F4\u066C\u06F5\u06F6\u06F7 میلیارد');
    });

    test('toman tenth is computed from rials (rounded once)', () {
      // 1,249.5 toman = 12,495 rial → 1.2495 thousand → 1.2.
      expect(
          formatCompactNumber(Money.rial(BigInt.from(12495)),
              unit: RialDisplayUnit.toman, digits: DigitSet.persian, words: w),
          '\u06F1\u066B\u06F2 هزار');
    });

    test('rial display unit uses rials as the displayed value', () {
      expect(
          formatCompactNumber(Money.rial(BigInt.from(1250000)),
              unit: RialDisplayUnit.rial, digits: DigitSet.persian, words: w),
          '\u06F1\u066B\u06F3 میلیون');
    });

    test('negative keeps the 3-7 sign; Latin digits', () {
      expect(
          formatCompactNumber(Money.rial(BigInt.from(-1250000)),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin, words: w),
          '${lrmMinus}125 هزار');
    });

    test('18-digit maximum stays exact on BigInt', () {
      expect(
          formatCompactNumber(Money.rial(Money.maxAbsMinor),
              unit: RialDisplayUnit.rial, digits: DigitSet.latin, words: w),
          '1,000,000,000 میلیارد');
    });

    test('other currencies are not formatted yet', () {
      expect(
          () => formatCompactNumber(Money(BigInt.from(100), Currency.usd),
              unit: RialDisplayUnit.toman, digits: DigitSet.latin, words: w),
          throwsUnsupportedError);
    });
  });

  test('MN-03 unit labels, FMX-04 order', () {
    String label(Currency c, [RialDisplayUnit u = RialDisplayUnit.toman]) =>
        unitLabel(c, unit: u, words: w);
    expect(<String>[
      label(Currency.irr, RialDisplayUnit.rial),
      label(Currency.irr),
      label(Currency.usd),
      label(Currency.eur),
      label(Currency.gbp),
      label(Currency.aed),
      label(Currency.tryLira),
    ], <String>['ریال', 'تومان', 'دلار', 'یورو', 'پوند', 'درهم', 'لیر']);
  });

  group('CA-05 spokenText', () {
    test('125,000 toman', () {
      expect(
          formatSpokenAmount(Money.rial(BigInt.from(1250000)),
              unit: RialDisplayUnit.toman, digits: DigitSet.persian, words: w),
          '\u06F1\u06F2\u06F5\u066C\u06F0\u06F0\u06F0 تومان');
    });

    test('negative 125,000 toman fills FMX-08 (no minus sign)', () {
      expect(
          formatSpokenAmount(Money.rial(BigInt.from(-1250000)),
              unit: RialDisplayUnit.toman, digits: DigitSet.persian, words: w),
          'منفی \u06F1\u06F2\u06F5\u066C\u06F0\u06F0\u06F0 تومان');
    });
  });
}
