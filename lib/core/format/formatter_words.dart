// T-055: the words the central formatters output (ESC-012 →
// ADVISOR_REPLY-012 Action 3; SE-19; table 9-4-c, FMX-01…FMX-09; FMX-09 since
// T-058, ADVISOR_REPLY-013, SE-20).
//
// This file holds no Persian text (MC-17) and imports nothing from
// `lib/design/` (ADVISOR_REPLY-012 refinement 1): the composition root builds
// one [FormatterWords] from the generated catalog `CopyFa` (KN-06) and passes
// it to the formatters. The sentence-like joins are whole patterns with
// parameters (FMX-07, FMX-08, FMX-09; KN-03), injected as functions.

/// FMX-07: the whole `datetime` pattern (DT-05), filled with the `date-long`
/// and `time` strings.
typedef DateTimePattern = String Function({
  required String date,
  required String time,
});

/// FMX-08: the whole CA-05 negative `spokenText` pattern, filled with the
/// unsigned number and its unit.
typedef NegativeSpokenPattern = String Function({required String amount});

/// FMX-09: the whole CA-05 / NC-09 label of a `critical` value, filled with
/// its spoken text and its status text.
typedef StatusSpokenPattern = String Function({
  required String value,
  required String status,
});

/// Every word of the central formatters, in the order of table 9-4-c.
final class FormatterWords {
  /// Checks the list lengths of FMX-01 (12), FMX-02 (7) and FMX-03 (12).
  FormatterWords({
    required List<String> jalaliMonths,
    required List<String> weekdaysFromSaturday,
    required List<String> gregorianMonths,
    required this.rial,
    required this.toman,
    required this.dollar,
    required this.euro,
    required this.pound,
    required this.dirham,
    required this.lira,
    required this.thousand,
    required this.million,
    required this.billion,
    required this.today,
    required this.yesterday,
    required this.tomorrow,
    required this.dateTime,
    required this.negativeSpoken,
    required this.statusSpoken,
  })  : jalaliMonths = _exactly(jalaliMonths, 12, 'jalaliMonths'),
        weekdaysFromSaturday =
            _exactly(weekdaysFromSaturday, 7, 'weekdaysFromSaturday'),
        gregorianMonths = _exactly(gregorianMonths, 12, 'gregorianMonths');

  /// FMX-01: Jalali months, Farvardin first (DT-05 names table).
  final List<String> jalaliMonths;

  /// FMX-02: weekdays, Saturday first (DT-03, DT-05).
  final List<String> weekdaysFromSaturday;

  /// FMX-03: Gregorian months, January first (DT-05 names table).
  final List<String> gregorianMonths;

  /// FMX-04 (MN-03): IRR in the rial display unit.
  final String rial;

  /// FMX-04 (MN-03): IRR in the toman display unit.
  final String toman;

  /// FMX-04 (MN-03): USD.
  final String dollar;

  /// FMX-04 (MN-03): EUR.
  final String euro;

  /// FMX-04 (MN-03): GBP.
  final String pound;

  /// FMX-04 (MN-03): AED.
  final String dirham;

  /// FMX-04 (MN-03): TRY.
  final String lira;

  /// FMX-05 (MN-04): ≥ 1,000.
  final String thousand;

  /// FMX-05 (MN-04): ≥ 1,000,000.
  final String million;

  /// FMX-05 (MN-04): ≥ 1,000,000,000 (and above, with grouping).
  final String billion;

  /// FMX-06 (DT-05 relative): the same day.
  final String today;

  /// FMX-06 (DT-05 relative): one day before.
  final String yesterday;

  /// FMX-06 (DT-05 relative): one day after.
  final String tomorrow;

  /// FMX-07.
  final DateTimePattern dateTime;

  /// FMX-08.
  final NegativeSpokenPattern negativeSpoken;

  /// FMX-09.
  final StatusSpokenPattern statusSpoken;

  static List<String> _exactly(List<String> words, int length, String name) {
    if (words.length != length) {
      throw ArgumentError.value(
          words.length, name, 'needs exactly $length words (table 9-4-c)');
    }
    return List<String>.unmodifiable(words);
  }
}
