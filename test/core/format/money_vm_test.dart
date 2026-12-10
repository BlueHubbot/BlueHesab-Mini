// T-056: MoneyVM and the bound money formatter (7-4; CA-01, CA-04, CA-05,
// CA-06; VI-20; MN-02, MN-03, MN-04; NM-02). Digits and separators are
// written as \u escapes (U+06F0…U+06F9 digits, U+066C group, U+200E U+2212
// negative sign, U+200E + plus sign); words are the spec texts.

import 'dart:io';

import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fa_words.dart';

const String lrmMinus = '\u200E\u2212';
const String lrmPlus = '\u200E+';

/// «\u06F1\u06F2\u06F5\u066C\u06F0\u06F0\u06F0» in Persian digits.
const String fa125000 = '\u06F1\u06F2\u06F5\u066C\u06F0\u06F0\u06F0';

final MoneyFormatter toman = MoneyFormatter(
    unit: RialDisplayUnit.toman, digits: DigitSet.persian, words: faWords());

/// [t] toman as rials (rial = toman × 10).
Money tomans(int t) => Money.rial(BigInt.from(t) * BigInt.from(10));

void main() {
  group('exact form (CA-01, CA-05, MN-03)', () {
    test('125,000 toman', () {
      final MoneyVM vm = toman(tomans(125000));
      expect(vm.numberText, fa125000);
      expect(vm.unitText, 'تومان');
      expect(vm.spokenText, '$fa125000 تومان');
      expect(vm.tone, AmountTone.neutral);
      expect(vm.statusText, isNull);
    });

    test('-125,000 toman: minus in the number, FMX-08 in the spoken text', () {
      final MoneyVM vm = toman(tomans(-125000));
      expect(vm.numberText, '$lrmMinus$fa125000');
      expect(vm.unitText, 'تومان');
      expect(vm.spokenText, 'منفی $fa125000 تومان');
    });

    test('the unit is never part of the number text (MN-03)', () {
      final MoneyVM vm = toman(tomans(125000));
      expect(vm.numberText.contains(vm.unitText), isFalse);
    });

    test('rial unit and Latin digits (MN-02, NM-01)', () {
      final MoneyFormatter rial = MoneyFormatter(
          unit: RialDisplayUnit.rial, digits: DigitSet.latin, words: faWords());
      final MoneyVM vm = rial(Money.rial(BigInt.from(1250000)));
      expect(vm.numberText, '1,250,000');
      expect(vm.unitText, 'ریال');
      expect(vm.spokenText, '1,250,000 ریال');
    });

    test('zero is neutral and unsigned', () {
      final MoneyVM vm = toman(tomans(0));
      expect(vm.numberText, '\u06F0');
      expect(vm.spokenText, '\u06F0 تومان');
    });
  });

  // T-064: a non-IRR amount (W-03, W-06; MN-03, CA-05; SE-23, ADVISOR_REPLY-016 A).
  group('non-IRR exact form (T-064)', () {
    /// «۱۲٫۵۰» in Persian digits.
    const String fa1250 = '\u06F1\u06F2\u066B\u06F5\u06F0';
    Money dollars(int cents) => Money(BigInt.from(cents), Currency.usd);

    test('12.50 dollars: number, unit and spoken text', () {
      final MoneyVM vm = toman(dollars(1250));
      expect(vm.numberText, fa1250);
      expect(vm.unitText, 'دلار');
      expect(vm.spokenText, '$fa1250 دلار');
      expect(vm.semanticsLabel, vm.spokenText);
    });

    // 3-7 rows USD 1250 / USD 1200 with their unit (MN-03, SE-23) and the
    // CA-05 follow-up of ADVISOR_REPLY-016: spokenText keeps the zeros.
    test('3-7 USD 1200 = 12.00 dollars, zeros kept in spokenText (CA-05)', () {
      const String fa1200 = '\u06F1\u06F2\u066B\u06F0\u06F0';
      final MoneyVM vm = toman(dollars(1200));
      expect(vm.numberText, fa1200);
      expect(vm.unitText, 'دلار');
      expect(vm.spokenText, '$fa1200 دلار');
      expect(vm.semanticsLabel, '$fa1200 دلار');
    });

    test('3-7 USD 1250 = 12.50 dollars, number + unit byte-exact (MN-03)', () {
      final MoneyVM vm = toman(dollars(1250));
      expect('${vm.numberText} ${vm.unitText}',
          '$fa1250 \u062F\u0644\u0627\u0631');
    });

    test('negative dollars fill FMX-08', () {
      final MoneyVM vm = toman(dollars(-1250));
      expect(vm.numberText, '$lrmMinus$fa1250');
      expect(vm.spokenText, 'منفی $fa1250 دلار');
    });

    test('positive tone adds U+200E +', () {
      expect(toman(dollars(1250), tone: AmountTone.positive).numberText,
          '$lrmPlus$fa1250');
    });

    test('euro unit label (W-06)', () {
      final MoneyVM vm =
          toman(Money(BigInt.from(87654321), Currency.eur));
      expect(vm.unitText, 'یورو');
      expect(vm.numberText.contains(vm.unitText), isFalse);
    });
  });

  group('tone (CA-04, VI-20, NM-02)', () {
    test('positive adds U+200E + before the number', () {
      final MoneyVM vm = toman(tomans(125000), tone: AmountTone.positive);
      expect(vm.numberText, '$lrmPlus$fa125000');
      expect(vm.spokenText, '$fa125000 تومان');
      expect(vm.tone, AmountTone.positive);
    });

    test('positive with zero or a negative amount is rejected', () {
      expect(() => toman(tomans(0), tone: AmountTone.positive),
          throwsArgumentError);
      expect(() => toman(tomans(-1), tone: AmountTone.positive),
          throwsArgumentError);
    });

    test('critical carries its status text', () {
      final MoneyVM vm = toman(tomans(-125000),
          tone: AmountTone.critical, statusText: 'S');
      expect(vm.tone, AmountTone.critical);
      expect(vm.statusText, 'S');
      expect(vm.numberText, '$lrmMinus$fa125000');
    });

    test('semanticsLabel: spokenText, or FMX-09 when critical (CA-05)', () {
      final MoneyVM plain = toman(tomans(125000));
      expect(plain.semanticsLabel, plain.spokenText);
      final MoneyVM up = toman(tomans(125000), tone: AmountTone.positive);
      expect(up.semanticsLabel, up.spokenText);
      final MoneyVM vm = toman(tomans(-125000),
          tone: AmountTone.critical, statusText: 'S');
      expect(vm.semanticsLabel, '${vm.spokenText}، S');
      expect(vm.semanticsLabel,
          faWords().statusSpoken(value: vm.spokenText, status: 'S'));
    });

    test('critical without a status text is rejected', () {
      expect(() => toman(tomans(1), tone: AmountTone.critical),
          throwsArgumentError);
      expect(() => toman(tomans(1), tone: AmountTone.critical, statusText: ''),
          throwsArgumentError);
    });

    test('the MoneyVM constructor asserts CA-04', () {
      expect(
          () => MoneyVM(
              numberText: 'n',
              unitText: 'u',
              spokenText: 's',
              tone: AmountTone.critical),
          throwsA(isA<AssertionError>()));
      expect(
          () => MoneyVM(
              numberText: 'n',
              unitText: 'u',
              spokenText: 's',
              tone: AmountTone.critical,
              statusText: 'S'),
          throwsA(isA<AssertionError>()),
          reason: 'CA-05: critical needs its semanticsLabel');
    });
  });

  group('compact form (MN-04, CA-06)', () {
    test('125,000 toman: compact number, exact tooltip and Semantics', () {
      final CompactMoneyVM c = toman.compact(tomans(125000));
      expect(c.money.numberText, '\u06F1\u06F2\u06F5 هزار');
      expect(c.money.unitText, 'تومان');
      expect(c.money.spokenText, '$fa125000 تومان');
      expect(c.money.tone, AmountTone.neutral);
      expect(c.exactText, fa125000);
    });

    test('negative compact keeps the sign and the exact spoken text', () {
      final CompactMoneyVM c = toman.compact(tomans(-1200000000));
      expect(c.money.numberText, '$lrmMinus\u06F1\u066B\u06F2 میلیارد');
      expect(c.money.spokenText.startsWith('منفی '), isTrue);
    });

    test('a component closure MoneyVM Function(BigInt) (7-5, 7-16-9)', () {
      MoneyVM format(BigInt minor) => toman(Money.rial(minor));
      expect(format(BigInt.from(1250000)).numberText, fa125000);
    });
  });

  test('lib/core has no Flutter import (plain value types)', () {
    final List<String> offenders = <String>[];
    for (final FileSystemEntity f
        in Directory('lib/core').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) {
        continue;
      }
      final List<String> lines = f.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String l = lines[i].trim();
        if (l.startsWith('import ') && l.contains('package:flutter')) {
          offenders.add('${f.path}:${i + 1}: $l');
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
