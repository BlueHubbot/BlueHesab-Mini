// T-052: central number formatter v0 — the number part of an amount and of a
// percentage (section 3: NM-01…NM-03, MN-01, MN-02, MN-05; vectors of 3-7).
// T-064: the other DD-01 currencies (W-03, W-06; ESC-016).
//
// Scope of v0 (ESC-012): numbers and symbols only. Words — the unit label
// («تومان», «ریال», MN-03), the compact words (MN-04), the spoken text of
// CA-05 and month or weekday names (DT-05 table) — are not produced here,
// because MC-17 allows Persian string literals only in the generated copy
// catalog, the Style Guide folder and fixtures, and the catalog has no rows
// for them yet. Callers put the unit next to the number as a separate widget
// (MN-03, RT-07), so the number text never contains it.
//
// Integer arithmetic on BigInt only; no floating point (MN-01). Persian
// digits and symbols are written from their code points, not as literals.
import '../money/money.dart';

/// Digit set of the output (NM-01). `auto` is resolved by the caller from
/// the language (Persian → [persian], English → [latin]).
enum DigitSet { persian, latin }

/// Display unit of IRR amounts (MN-02): a user setting, default toman.
enum RialDisplayUnit { toman, rial }

/// Left-to-right mark (U+200E) put before a minus sign (vectors of 3-7).
const int _lrm = 0x200E;

/// Minus sign «−» (U+2212, NM-03), for both digit sets.
const int _minus = 0x2212;

/// Persian digit zero (U+06F0); the ten digits follow it (NM-01).
const int _persianZero = 0x06F0;

/// CLDR `fa` symbols (NM-02): group U+066C, decimal U+066B, percent U+066A.
const int _persianGroup = 0x066C;
const int _persianDecimal = 0x066B;
const int _persianPercent = 0x066A;

/// CLDR `en` symbols paired with Latin digits (NM-02).
const int _latinGroup = 0x002C;
const int _latinDecimal = 0x002E;
const int _latinPercent = 0x0025;

final BigInt _ten = BigInt.from(10);

/// The number text of [money] (the `numberText` of `MoneyVM`, CA-01):
/// sign, digits of [digits], three-digit groups and the decimal part.
///
/// IRR: in [RialDisplayUnit.toman] the value is rial ÷ 10 with one decimal
/// when the rial amount is not a multiple of ten (MN-02); in
/// [RialDisplayUnit.rial] it is the rial amount.
///
/// Other DD-01 currencies (T-064; W-03, W-06): the minor units divided by
/// 10^`minorDigits`, always with `minorDigits` fraction digits (ESC-016
/// default A: 1250 cents → 12.50, 1200 → 12.00); [unit] does not apply to
/// them and nothing is converted (MN-01, MN-06).
///
/// A negative amount starts with U+200E U+2212 (3-7).
String formatAmountNumber(
  Money money, {
  required RialDisplayUnit unit,
  required DigitSet digits,
}) {
  final BigInt abs = money.minor.abs();
  final String body = money.currency != Currency.irr
      ? _withMinorDigits(abs, money.currency.minorDigits, digits)
      : switch (unit) {
          RialDisplayUnit.rial => _grouped(abs, digits),
          RialDisplayUnit.toman => _withTenth(abs ~/ _ten, abs % _ten, digits),
        };
  return money.minor.isNegative ? '${_negativeSign()}$body' : body;
}

/// A percentage given in tenths of a percent ([tenths] = 125 is 12.5 %),
/// with at most one decimal, the trailing zero dropped, and the percent sign
/// of [digits] (MN-05, NM-02). A negative value starts with U+200E U+2212.
///
/// The caller rounds to tenths (the rounding rule belongs to the figure,
/// e.g. HM-04 for the Home comparison line); this function never rounds.
String formatPercentTenths(int tenths, {required DigitSet digits}) {
  final BigInt abs = BigInt.from(tenths).abs();
  final StringBuffer out = StringBuffer();
  if (tenths < 0) {
    out.write(_negativeSign());
  }
  out.write(_withTenth(abs ~/ _ten, abs % _ten, digits));
  out.writeCharCode(
      digits == DigitSet.persian ? _persianPercent : _latinPercent);
  return out.toString();
}

/// The sign that starts a negative number: U+200E then U+2212 (3-7).
/// Shared with the word-bearing formatters (T-055).
String negativeNumberSign() => _negativeSign();

/// [whole] (≥ 0) grouped in threes, then the decimal sign of [digits] and
/// [tenth] unless it is zero (NM-02, NM-03). Shared with T-055.
String formatWholeAndTenth(BigInt whole, BigInt tenth, DigitSet digits) =>
    _withTenth(whole, tenth, digits);

/// The ASCII digits of [ascii] written in [digits] (NM-01); other
/// characters are kept. Shared with T-055 (date and time strings).
String localizeDigits(String ascii, DigitSet digits) =>
    _digitText(ascii, digits);

/// U+200E then U+2212.
String _negativeSign() => String.fromCharCodes(const <int>[_lrm, _minus]);

/// [whole] grouped, then the decimal sign and [tenth] unless it is zero.
String _withTenth(BigInt whole, BigInt tenth, DigitSet digits) {
  final String grouped = _grouped(whole, digits);
  if (tenth == BigInt.zero) {
    return grouped;
  }
  final int decimal =
      digits == DigitSet.persian ? _persianDecimal : _latinDecimal;
  return '$grouped${String.fromCharCode(decimal)}'
      '${_digitText(tenth.toString(), digits)}';
}

/// [minor] (≥ 0) of a currency with [fractionDigits] decimals: the whole
/// part grouped, then the decimal sign of [digits] and exactly
/// [fractionDigits] digits, zeros kept (T-064, ESC-016 default A).
String _withMinorDigits(BigInt minor, int fractionDigits, DigitSet digits) {
  if (fractionDigits == 0) {
    return _grouped(minor, digits);
  }
  final BigInt scale = _ten.pow(fractionDigits);
  final String grouped = _grouped(minor ~/ scale, digits);
  final String fraction =
      (minor % scale).toString().padLeft(fractionDigits, '0');
  final int decimal =
      digits == DigitSet.persian ? _persianDecimal : _latinDecimal;
  return '$grouped${String.fromCharCode(decimal)}'
      '${_digitText(fraction, digits)}';
}

/// [value] (≥ 0) in groups of three (NM-03, never the lakh system).
String _grouped(BigInt value, DigitSet digits) {
  final String ascii = value.toString();
  final int group = digits == DigitSet.persian ? _persianGroup : _latinGroup;
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < ascii.length; i++) {
    if (i > 0 && (ascii.length - i) % 3 == 0) {
      out.writeCharCode(group);
    }
    out.write(ascii[i]);
  }
  return _digitText(out.toString(), digits);
}

/// ASCII digits of [ascii] in the digit set [digits]; other characters kept.
String _digitText(String ascii, DigitSet digits) {
  if (digits == DigitSet.latin) {
    return ascii;
  }
  final StringBuffer out = StringBuffer();
  for (final int unit in ascii.codeUnits) {
    final int d = unit - 0x30;
    out.writeCharCode(d >= 0 && d <= 9 ? _persianZero + d : unit);
  }
  return out.toString();
}
