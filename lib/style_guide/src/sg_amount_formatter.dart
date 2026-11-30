// TEMP until the central money formatter (M1, Builder-Domain): the one
// amount of the Style Guide token section (T-010; DS-01, NM-01…NM-03,
// MN-01…MN-03). Used only on this development page (SG-02); product code
// never imports it. Integer arithmetic on `BigInt` only, no floating point (MN-01).

/// Persian digit zero (U+06F0); the ten digits follow it (NM-01).
const int _persianZero = 0x06F0;

/// Persian thousands separator «٬» (U+066C, NM-02).
const int _persianGroup = 0x066C;

/// Persian decimal separator «٫» (U+066B, NM-02).
const int _persianDecimal = 0x066B;

/// Minus sign «−» (U+2212, NM-03), for both digit sets.
const int _minus = 0x2212;

final BigInt _ten = BigInt.from(10);

/// Writes ASCII digits of [ascii] as Persian digits unless [latinDigits].
String sgDigits(String ascii, {required bool latinDigits}) {
  if (latinDigits) {
    return ascii;
  }
  final StringBuffer out = StringBuffer();
  for (final int unit in ascii.codeUnits) {
    final int d = unit - 48;
    out.writeCharCode(d >= 0 && d <= 9 ? _persianZero + d : unit);
  }
  return out.toString();
}

/// The number part of an IRR amount shown in toman (MN-02: toman = rial / 10,
/// one decimal when the rial amount is not a multiple of ten), grouped by
/// three (NM-03), with the symbols of the chosen digit set (NM-02). The unit
/// label is a separate widget (MN-03, RT-07).
String sgTomanNumber(BigInt rial, {required bool latinDigits}) {
  final bool negative = rial.isNegative;
  final BigInt abs = rial.abs();
  final String whole = (abs ~/ _ten).toString();
  final int tenth = (abs % _ten).toInt();
  final String group =
      latinDigits ? ',' : String.fromCharCode(_persianGroup);
  final String decimal =
      latinDigits ? '.' : String.fromCharCode(_persianDecimal);

  final StringBuffer grouped = StringBuffer();
  for (int i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) {
      grouped.write(group);
    }
    grouped.write(whole[i]);
  }
  String text = grouped.toString();
  if (tenth != 0) {
    text = '$text$decimal$tenth';
  }
  text = sgDigits(text, latinDigits: latinDigits);
  return negative ? '${String.fromCharCode(_minus)}$text' : text;
}
