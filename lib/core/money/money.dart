// T-052: the domain money value (DATA_MODEL §3, DD-01…DD-05; MN-01, NM-06).
//
// Integer minor units plus a currency, nothing else: no floating point anywhere on
// the money path (MN-01, AGENTS.md). Display (toman, digits, separators) is
// the central formatter's job (`lib/core/format/number_formatter.dart`).

/// The v0.1 currency table (DD-01): ISO-like code and `minor_digits`.
///
/// IRR counts rials (0 decimals); the others count 1/100. The table is fixed
/// by DD-01; a new currency is a data-model change (D2), not an edit here.
enum Currency {
  irr('IRR', 0),
  usd('USD', 2),
  eur('EUR', 2),
  gbp('GBP', 2),
  aed('AED', 2),
  tryLira('TRY', 2);

  const Currency(this.code, this.minorDigits);

  /// The stored code (`currencies.code`, DATA_MODEL §5).
  final String code;

  /// Decimal digits of the minor unit (`currencies.minor_digits`).
  final int minorDigits;

  /// The currency with [code], or `null` when the table has none.
  static Currency? fromCode(String code) {
    for (final Currency c in Currency.values) {
      if (c.code == code) {
        return c;
      }
    }
    return null;
  }
}

/// An amount: [minor] units of [currency] (DATA_MODEL §3).
///
/// Invariant (AM-01, NM-06): |minor| ≤ 10^18 − 1, that is, at most 18
/// decimal digits; the constructor rejects anything larger.
final class Money {
  Money(this.minor, this.currency) {
    if (minor.abs() > maxAbsMinor) {
      throw ArgumentError.value(
          minor, 'minor', 'more than 18 digits (AM-01, NM-06)');
    }
  }

  /// IRR amount in rials (the minor unit of IRR, DD-01).
  factory Money.rial(BigInt rial) => Money(rial, Currency.irr);

  /// Largest absolute value of [minor]: 10^18 − 1.
  static final BigInt maxAbsMinor = BigInt.from(10).pow(18) - BigInt.one;

  /// Minor units (rial for IRR, 1/100 for the others).
  final BigInt minor;

  /// The currency of [minor].
  final Currency currency;

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => 'Money(${currency.code} $minor)';
}
