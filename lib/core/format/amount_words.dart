// T-055: the word-bearing parts of an amount (ADVISOR_REPLY-012 Action 3):
// the unit label (MN-03, FMX-04), the compact form (MN-04, FMX-05; 3-7
// compact vectors) and the spoken text (CA-05, FMX-08).
//
// Words come only from an injected [FormatterWords] (no Persian literal here,
// MC-17). The unit label is never part of a number text: the widget puts it
// next to the number island (MN-03, RT-07). Integer arithmetic on BigInt only
// (MN-01).
import '../money/money.dart';
import 'formatter_words.dart';
import 'number_formatter.dart';

final BigInt _ten = BigInt.from(10);
final BigInt _two = BigInt.two;
final BigInt _thousand = BigInt.from(1000);

/// The MN-03 unit label of [currency]; IRR depends on [unit] (MN-02).
String unitLabel(
  Currency currency, {
  required RialDisplayUnit unit,
  required FormatterWords words,
}) =>
    switch (currency) {
      Currency.irr => unit == RialDisplayUnit.toman ? words.toman : words.rial,
      Currency.usd => words.dollar,
      Currency.eur => words.euro,
      Currency.gbp => words.pound,
      Currency.aed => words.dirham,
      Currency.tryLira => words.lira,
    };

/// The compact number text of [money] (MN-04, CA-06), without the unit.
///
/// Below 1,000 display units it is the exact number ([formatAmountNumber]).
/// Otherwise the value is divided by the largest tier it reaches (thousand,
/// million, billion; above a billion still billion, grouped), rounded half up
/// to one decimal with integer arithmetic on the absolute value, then
/// followed by one space and the tier word. A value that rounds to 1,000 of
/// a tier moves to the next tier (T-055 D0). Toman values are computed from
/// rials, so the toman tenth is never rounded twice. IRR only (as T-052).
String formatCompactNumber(
  Money money, {
  required RialDisplayUnit unit,
  required DigitSet digits,
  required FormatterWords words,
}) {
  if (money.currency != Currency.irr) {
    throw UnsupportedError(
        'formatCompactNumber formats IRR only (T-055); got '
        '${money.currency.code}');
  }
  final BigInt abs = money.minor.abs();
  // Tenths of the display unit: a toman is ten rials.
  final BigInt tenths = unit == RialDisplayUnit.toman ? abs : abs * _ten;
  if (tenths < _thousand * _ten) {
    return formatAmountNumber(money, unit: unit, digits: digits);
  }
  final List<String> tierWords = <String>[
    words.thousand,
    words.million,
    words.billion,
  ];
  int tier = 1;
  while (tier < 3 && tenths >= _thousand.pow(tier + 1) * _ten) {
    tier++;
  }
  BigInt rounded = _halfUp(tenths, _thousand.pow(tier));
  if (rounded >= _thousand * _ten && tier < 3) {
    tier++;
    rounded = _halfUp(tenths, _thousand.pow(tier));
  }
  final String number =
      formatWholeAndTenth(rounded ~/ _ten, rounded % _ten, digits);
  final String sign = money.minor.isNegative ? negativeNumberSign() : '';
  return '$sign$number ${tierWords[tier - 1]}';
}

/// The CA-05 `spokenText` of [money]: the unsigned number, one space and the
/// unit label; a negative amount fills the FMX-08 pattern with that text
/// (e.g. «۱۲۵٬۰۰۰ تومان», «منفی ۱۲۵٬۰۰۰ تومان»). Every DD-01 currency
/// since T-064 (its number from [formatAmountNumber]).
String formatSpokenAmount(
  Money money, {
  required RialDisplayUnit unit,
  required DigitSet digits,
  required FormatterWords words,
}) {
  final String number = formatAmountNumber(
    Money(money.minor.abs(), money.currency),
    unit: unit,
    digits: digits,
  );
  final String amount =
      '$number ${unitLabel(money.currency, unit: unit, words: words)}';
  return money.minor.isNegative
      ? words.negativeSpoken(amount: amount)
      : amount;
}

/// [value] ÷ [divisor] rounded half up, in integers ([value] ≥ 0).
BigInt _halfUp(BigInt value, BigInt divisor) =>
    (value * _two + divisor) ~/ (divisor * _two);
