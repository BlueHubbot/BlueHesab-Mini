// T-053: the 3-7 input vectors and the NM-05 / NM-06 rules for typed
// numbers, byte for byte. Inputs are built from \u escapes so every digit and
// separator is explicit: U+06F0… Persian digits, U+0660… Arabic-Indic
// digits, U+066C group, U+066B decimal, U+060C Arabic comma, U+200C ZWNJ,
// U+00A0 no-break space.

import 'dart:io';

import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/format/number_input.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

NumberInputResult<DecimalInput> integer(String s) =>
    parseNumberInput(s, maxFractionDigits: 0);

NumberInputResult<DecimalInput> oneDecimal(String s,
        {bool slashIsDecimal = false}) =>
    parseNumberInput(s, maxFractionDigits: 1, slashIsDecimal: slashIsDecimal);

NumberInputOk<DecimalInput> ok(int unscaled, int fractionDigits) =>
    NumberInputOk<DecimalInput>(
        DecimalInput(BigInt.from(unscaled), fractionDigits));

NumberInputRejected<DecimalInput> rejected(NumberInputError e) =>
    NumberInputRejected<DecimalInput>(e);

void main() {
  group('3-7 input vectors', () {
    test('Persian, Latin and Arabic-Indic 1,250,000 = 1250000', () {
      // ۱٬۲۵۰٬۰۰۰
      expect(integer('۱٬۲۵۰٬۰۰۰'),
          ok(1250000, 0));
      expect(integer('1,250,000'), ok(1250000, 0));
      // ١٬٢٥٠٬٠٠٠
      expect(integer('١٬٢٥٠٬٠٠٠'),
          ok(1250000, 0));
    });

    test('12.5 from U+066B, full stop and, where allowed, slash', () {
      // ۱۲٫۵
      expect(oneDecimal('۱۲٫۵'), ok(125, 1));
      expect(oneDecimal('12.5'), ok(125, 1));
      // ۱۲/۵
      expect(oneDecimal('۱۲/۵', slashIsDecimal: true),
          ok(125, 1));
    });

    test('abc is a recoverable error, not a value', () {
      expect(integer('abc'), rejected(NumberInputError.invalid));
      expect(oneDecimal('abc'), rejected(NumberInputError.invalid));
    });
  });

  group('NM-05 rules', () {
    test('every group separator is dropped, wherever it is', () {
      for (final String sep in <String>[
        '٬',
        ',',
        '،',
        ' ',
        '‌',
        ' ',
      ]) {
        expect(integer('1${sep}250${sep}000'), ok(1250000, 0),
            reason: 'U+${sep.runes.first.toRadixString(16)}');
        expect(integer('${sep}12$sep'), ok(12, 0));
      }
    });

    test('mixed digit sets are one number', () {
      expect(integer('۱٢2,3'), ok(1223, 0));
    });

    test('slash is not a decimal sign unless the field allows it', () {
      expect(oneDecimal('12/5'), rejected(NumberInputError.invalid));
    });

    test('a decimal sign in a field without decimals is rejected', () {
      expect(integer('12.5'), rejected(NumberInputError.decimalNotAllowed));
      expect(integer('12٫'), rejected(NumberInputError.decimalNotAllowed));
    });

    test('fraction digits: trailing zeros ignored, the rest bounded', () {
      expect(oneDecimal('12.50'), ok(125, 1));
      expect(oneDecimal('12.0'), ok(12, 0));
      expect(oneDecimal('12.'), ok(12, 0));
      expect(oneDecimal('.5'), ok(5, 1));
      expect(oneDecimal('12.55'),
          rejected(NumberInputError.tooManyFractionDigits));
    });

    test('two decimal signs, a sign or other symbols are invalid', () {
      expect(oneDecimal('1.2.3'), rejected(NumberInputError.invalid));
      expect(oneDecimal('1.2٫3'), rejected(NumberInputError.invalid));
      expect(integer('-12'), rejected(NumberInputError.invalid));
      expect(integer('−12'), rejected(NumberInputError.invalid));
      expect(integer('+12'), rejected(NumberInputError.invalid));
      expect(integer('12%'), rejected(NumberInputError.invalid));
      expect(oneDecimal('.'), rejected(NumberInputError.invalid));
    });

    test('empty input is its own kind', () {
      expect(integer(''), rejected(NumberInputError.empty));
      expect(integer(' ٬, '), rejected(NumberInputError.empty));
    });
  });

  group('NM-06: 18 digits', () {
    test('18 digits accepted, 19 rejected, leading zeros free', () {
      expect(integer('999,999,999,999,999,999'),
          NumberInputOk<DecimalInput>(
              DecimalInput(Money.maxAbsMinor, 0)));
      expect(integer('1,000,000,000,000,000,000'),
          rejected(NumberInputError.tooManyDigits));
      expect(integer('000000000000000000012'), ok(12, 0));
    });
  });

  group('rialFromInput and parseRialInput (MN-02, DD-01)', () {
    Money rial(int v) => Money.rial(BigInt.from(v));

    test('toman: one decimal, rial = toman x 10', () {
      expect(parseRialInput('12.5', unit: RialDisplayUnit.toman),
          NumberInputOk<Money>(rial(125)));
      expect(parseRialInput('1,250,000', unit: RialDisplayUnit.toman),
          NumberInputOk<Money>(rial(12500000)));
      expect(parseRialInput('0', unit: RialDisplayUnit.toman),
          NumberInputOk<Money>(rial(0)));
      expect(parseRialInput('12.55', unit: RialDisplayUnit.toman),
          const NumberInputRejected<Money>(
              NumberInputError.tooManyFractionDigits));
    });

    test('rial: no decimal', () {
      expect(parseRialInput('12,500,000', unit: RialDisplayUnit.rial),
          NumberInputOk<Money>(rial(12500000)));
      expect(parseRialInput('12.5', unit: RialDisplayUnit.rial),
          const NumberInputRejected<Money>(
              NumberInputError.decimalNotAllowed));
      expect(
          rialFromInput(DecimalInput(BigInt.from(125), 1), RialDisplayUnit.rial),
          const NumberInputRejected<Money>(
              NumberInputError.decimalNotAllowed));
    });

    test('toman x 10 beyond 18 digits is rejected, not thrown', () {
      // 18 toman digits are 19 rial digits.
      expect(
          parseRialInput('999,999,999,999,999,999',
              unit: RialDisplayUnit.toman),
          const NumberInputRejected<Money>(NumberInputError.tooManyDigits));
      expect(
          parseRialInput('99,999,999,999,999,999.9',
              unit: RialDisplayUnit.toman),
          NumberInputOk<Money>(Money.rial(Money.maxAbsMinor)));
    });

    test('round trip with the central formatter for the 3-7 amounts', () {
      for (final int v in <int>[12500000, 125, 0, 999, 1000]) {
        for (final RialDisplayUnit unit in RialDisplayUnit.values) {
          for (final DigitSet digits in DigitSet.values) {
            final String shown =
                formatAmountNumber(rial(v), unit: unit, digits: digits);
            expect(parseRialInput(shown, unit: unit),
                NumberInputOk<Money>(rial(v)),
                reason: '$v ${unit.name} ${digits.name}: $shown');
          }
        }
      }
    });
  });

  test('parser sources have no floating-point type (MN-01)', () {
    final String src =
        File('lib/core/format/number_input.dart').readAsStringSync();
    expect(RegExp(r'\bdouble\b').hasMatch(src), isFalse);
  });
}
