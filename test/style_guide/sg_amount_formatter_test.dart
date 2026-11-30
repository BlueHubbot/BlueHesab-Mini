// T-010: the Style Guide amount (DS-01, NM-01…NM-03, MN-01, MN-02;
// acceptance criterion 4). Expected strings use \u escapes so every digit
// and separator is explicit.

import 'dart:io';

import 'package:bluehesab_mini/fixtures/app_fixtures.dart';
import 'package:bluehesab_mini/style_guide/src/sg_amount_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normal total balance in Persian digits with Persian separators', () {
    // 40,250,000 toman = 402,500,000 rial.
    expect(
        sgTomanNumber(normalSet.statedTotals!.totalBalance.minor,
            latinDigits: false),
        '۴۰٬۲۵۰٬۰۰۰');
  });

  test('W-01 and W-02 keep all 15 digits (BigInt, no rounding)', () {
    expect(sgTomanNumber(WorstSet.w01.minor, latinDigits: true),
        '987,654,321,012,345');
    expect(sgTomanNumber(WorstSet.w02.minor, latinDigits: true),
        '−987,654,321,012,345');
  });

  test('toman = rial / 10, one decimal when not a multiple of ten (MN-02)',
      () {
    expect(sgTomanNumber(BigInt.from(125), latinDigits: true), '12.5');
    expect(sgTomanNumber(BigInt.from(125), latinDigits: false),
        '۱۲٫۵');
    expect(sgTomanNumber(BigInt.zero, latinDigits: true), '0');
    expect(sgTomanNumber(BigInt.from(-10000), latinDigits: true),
        '−1,000');
  });

  test('larger than 64 bits still exact', () {
    final BigInt rial = BigInt.parse('123456789012345678901230');
    expect(sgTomanNumber(rial, latinDigits: true),
        '12,345,678,901,234,567,890,123');
  });

  test('formatter source has no double (MN-01)', () {
    final String src =
        File('lib/style_guide/src/sg_amount_formatter.dart').readAsStringSync();
    expect(RegExp(r'\bdouble\b').hasMatch(src), isFalse);
  });
}
