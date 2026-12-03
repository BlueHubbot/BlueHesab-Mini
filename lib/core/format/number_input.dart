// T-053: parser of typed numbers (NM-05, NM-06) and of IRR amounts typed in
// the display unit (MN-02, DD-01; vectors of the 3-7 input table).
//
// Exact decimals only: the value is a BigInt plus a count of fraction digits;
// no floating point anywhere (MN-01). The parser never produces text for the
// user: a rejected input returns an error kind, and the field shows the
// catalog message and keeps what the user typed (3-7 row "abc"; MC-17, the
// Persian message is not written here). Characters are matched by code
// point, never by Persian literals (MC-17).
import '../money/money.dart';
import 'number_formatter.dart' show RialDisplayUnit;

/// Why an input was rejected. Every kind is recoverable: the field keeps the
/// text and shows the catalog message for the kind.
enum NumberInputError {
  /// Nothing but separators (or nothing at all) was typed.
  empty,

  /// A character that is not a digit, a separator or an allowed decimal
  /// sign, or a second decimal sign.
  invalid,

  /// A decimal sign in a field whose value has no decimals.
  decimalNotAllowed,

  /// More fraction digits than the field allows (trailing zeros ignored).
  tooManyFractionDigits,

  /// More than 18 digits in the value (NM-06, AM-01).
  tooManyDigits,
}

/// An exact decimal typed by the user: [unscaled] / 10^[fractionDigits].
/// Trailing zeros of the fraction are removed, so 12.50 is (125, 1).
final class DecimalInput {
  const DecimalInput(this.unscaled, this.fractionDigits);

  /// The digits of the value without its decimal sign (never negative).
  final BigInt unscaled;

  /// How many of the digits of [unscaled] are after the decimal sign.
  final int fractionDigits;

  @override
  bool operator ==(Object other) =>
      other is DecimalInput &&
      other.unscaled == unscaled &&
      other.fractionDigits == fractionDigits;

  @override
  int get hashCode => Object.hash(unscaled, fractionDigits);

  @override
  String toString() => 'DecimalInput($unscaled e-$fractionDigits)';
}

/// The result of parsing: a value of type [T] or an error kind.
sealed class NumberInputResult<T> {
  const NumberInputResult();
}

/// Accepted input.
final class NumberInputOk<T> extends NumberInputResult<T> {
  const NumberInputOk(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is NumberInputOk<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'NumberInputOk($value)';
}

/// Rejected input; the field keeps the text (3-7).
final class NumberInputRejected<T> extends NumberInputResult<T> {
  const NumberInputRejected(this.error);

  final NumberInputError error;

  @override
  bool operator ==(Object other) =>
      other is NumberInputRejected<T> && other.error == error;

  @override
  int get hashCode => error.hashCode;

  @override
  String toString() => 'NumberInputRejected(${error.name})';
}

/// Group separators dropped by NM-05: U+066C, comma, U+060C, space, U+200C
/// (zero-width non-joiner) and U+00A0 (no-break space).
const Set<int> _groupSeparators = <int>{
  0x066C,
  0x002C,
  0x060C,
  0x0020,
  0x200C,
  0x00A0,
};

/// Decimal signs accepted by NM-05 in every number field: U+066B and full stop.
const Set<int> _decimalSigns = <int>{0x066B, 0x002E};

/// The solidus, a decimal sign only where the caller allows it (NM-05).
const int _slash = 0x002F;

/// Largest value of 18 digits (NM-06), the same bound as [Money.maxAbsMinor].
final BigInt _maxValue = BigInt.from(10).pow(18) - BigInt.one;

final BigInt _ten = BigInt.from(10);

/// Value 0…9 of a Latin, Persian (U+06F0…) or Arabic-Indic (U+0660…) digit,
/// or -1 for any other code point (NM-05).
int _digitValue(int c) {
  if (c >= 0x0030 && c <= 0x0039) {
    return c - 0x0030;
  }
  if (c >= 0x06F0 && c <= 0x06F9) {
    return c - 0x06F0;
  }
  if (c >= 0x0660 && c <= 0x0669) {
    return c - 0x0660;
  }
  return -1;
}

/// Parses what the user typed into an exact decimal (NM-05).
///
/// Digits may be Persian, Arabic-Indic or Latin, mixed. The NM-05 group
/// separators are dropped wherever they are. U+066B and `.` are decimal
/// signs; `/` is one only when [slashIsDecimal] is true (NM-05: "only in this
/// field"). [maxFractionDigits] is the number of decimals the field accepts
/// (0 for a field without decimals). No sign is accepted: the sign of an
/// amount comes from its type (T-053, D0).
NumberInputResult<DecimalInput> parseNumberInput(
  String text, {
  required int maxFractionDigits,
  bool slashIsDecimal = false,
}) {
  final StringBuffer digits = StringBuffer();
  int fractionDigits = 0;
  bool seenDecimal = false;
  for (final int c in text.runes) {
    final int d = _digitValue(c);
    if (d >= 0) {
      digits.writeCharCode(0x0030 + d);
      if (seenDecimal) {
        fractionDigits++;
      }
    } else if (_groupSeparators.contains(c)) {
      continue;
    } else if (_decimalSigns.contains(c) || (slashIsDecimal && c == _slash)) {
      if (seenDecimal) {
        return const NumberInputRejected<DecimalInput>(
            NumberInputError.invalid);
      }
      seenDecimal = true;
    } else {
      return const NumberInputRejected<DecimalInput>(NumberInputError.invalid);
    }
  }
  if (digits.isEmpty) {
    return NumberInputRejected<DecimalInput>(
        seenDecimal ? NumberInputError.invalid : NumberInputError.empty);
  }
  if (seenDecimal && maxFractionDigits == 0) {
    return const NumberInputRejected<DecimalInput>(
        NumberInputError.decimalNotAllowed);
  }
  BigInt unscaled = BigInt.parse(digits.toString());
  while (fractionDigits > 0 && unscaled % _ten == BigInt.zero) {
    unscaled = unscaled ~/ _ten;
    fractionDigits--;
  }
  if (fractionDigits > maxFractionDigits) {
    return const NumberInputRejected<DecimalInput>(
        NumberInputError.tooManyFractionDigits);
  }
  if (unscaled > _maxValue) {
    return const NumberInputRejected<DecimalInput>(
        NumberInputError.tooManyDigits);
  }
  return NumberInputOk<DecimalInput>(DecimalInput(unscaled, fractionDigits));
}

/// The rial amount of [input] typed in [unit] (MN-02, DD-01): toman allows
/// one decimal (rial = toman × 10), rial allows none. The result is within
/// the 18-digit bound of [Money] (NM-06, AM-01) or an error.
NumberInputResult<Money> rialFromInput(
  DecimalInput input,
  RialDisplayUnit unit,
) {
  final int allowed = switch (unit) {
    RialDisplayUnit.toman => 1,
    RialDisplayUnit.rial => 0,
  };
  if (input.fractionDigits > allowed) {
    return NumberInputRejected<Money>(allowed == 0
        ? NumberInputError.decimalNotAllowed
        : NumberInputError.tooManyFractionDigits);
  }
  final BigInt rial =
      input.unscaled * _ten.pow(allowed - input.fractionDigits);
  if (rial > Money.maxAbsMinor) {
    return const NumberInputRejected<Money>(NumberInputError.tooManyDigits);
  }
  return NumberInputOk<Money>(Money.rial(rial));
}

/// [text] typed in an IRR amount field shown in [unit]: [parseNumberInput]
/// with the decimals of the unit, then [rialFromInput].
NumberInputResult<Money> parseRialInput(
  String text, {
  required RialDisplayUnit unit,
  bool slashIsDecimal = false,
}) {
  final NumberInputResult<DecimalInput> parsed = parseNumberInput(
    text,
    maxFractionDigits: unit == RialDisplayUnit.toman ? 1 : 0,
    slashIsDecimal: slashIsDecimal,
  );
  return switch (parsed) {
    NumberInputOk<DecimalInput>(:final DecimalInput value) =>
      rialFromInput(value, unit),
    NumberInputRejected<DecimalInput>(:final NumberInputError error) =>
      NumberInputRejected<Money>(error),
  };
}
