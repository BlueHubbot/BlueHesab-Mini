// T-056: the composition root builds FormatterWords from the generated
// catalog (ADVISOR_REPLY-012 Action 3; KN-06; table 9-4-c FMX-01…FMX-08).
// Spot checks against CopyFa; the full DT-05 / MN-03 / MN-04 binding stays in
// test/design/copy (T-054) and the vectors in test/core/format (T-055).

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/core/format/formatter_words.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final FormatterWords w = formatterWordsFa();

  test('list ends follow table 9-4-c order', () {
    expect(w.jalaliMonths.first, CopyFa.fmx01Farvardin);
    expect(w.jalaliMonths.last, CopyFa.fmx01Esfand);
    expect(w.weekdaysFromSaturday.first, CopyFa.fmx02Saturday);
    expect(w.weekdaysFromSaturday.last, CopyFa.fmx02Friday);
    expect(w.gregorianMonths.first, CopyFa.fmx03January);
    expect(w.gregorianMonths.last, CopyFa.fmx03December);
  });

  test('units, compact and relative words (FMX-04…FMX-06)', () {
    expect(w.toman, CopyFa.fmx04Toman);
    expect(w.rial, CopyFa.fmx04Rial);
    expect(w.lira, CopyFa.fmx04Lira);
    expect(w.thousand, CopyFa.fmx05Thousand);
    expect(w.billion, CopyFa.fmx05Billion);
    expect(w.today, CopyFa.fmx06Today);
    expect(w.tomorrow, CopyFa.fmx06Tomorrow);
  });

  test('whole patterns are the catalog functions (FMX-07…FMX-09; KN-03)', () {
    expect(w.dateTime(date: 'D', time: 'T'),
        CopyFa.fmx07(date: 'D', time: 'T'));
    expect(w.negativeSpoken(amount: 'A'), CopyFa.fmx08(amount: 'A'));
    expect(w.statusSpoken(value: 'V', status: 'S'),
        CopyFa.fmx09(value: 'V', status: 'S'));
  });
}
