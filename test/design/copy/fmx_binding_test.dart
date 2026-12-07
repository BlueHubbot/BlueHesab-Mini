// FMX rows bound to the section 3 tables they repeat (T-054; SE-19,
// ESC-012 → ADVISOR_REPLY-012 Action 4, binding half): the DT-05 names
// table, the MN-03 unit labels and the MN-04 compact words. Same order, same
// bytes; read from the spec file, so a change on either side fails here.

import 'dart:io';

import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:flutter_test/flutter_test.dart';

const String _section3 = 'docs/design/ui-spec/03-typography-rtl.md';

final RegExp _quoted = RegExp('«([^»]*)»');

String _spec() => File(_section3).readAsStringSync();

/// Values of the DT-05 names table row whose first cell is [label].
List<String> _namesRow(String label) {
  for (final String line in _spec().split('\n')) {
    final String l = line.trim();
    if (!l.startsWith('| $label |')) {
      continue;
    }
    final List<String> cells = l.split('|');
    return cells[2].split('،').map((String w) => w.trim()).toList();
  }
  fail('DT-05 names row "$label" not found in $_section3');
}

/// «…» texts of the bullet that starts with `**[id]:**`, up to [stop] (the
/// first occurrence after the bullet start), or the whole bullet.
List<String> _bulletQuotes(String id, {String? stop}) {
  final String line = _spec()
      .split('\n')
      .firstWhere((String l) => l.contains('**$id:**'),
          orElse: () => fail('$id not found in $_section3'));
  final String scope = stop == null ? line : line.split(stop).first;
  return _quoted
      .allMatches(scope)
      .map((RegExpMatch m) => m.group(1)!)
      .toList();
}

void main() {
  test('FMX-01 = DT-05 Jalali months, in order', () {
    expect(<String>[
      CopyFa.fmx01Farvardin,
      CopyFa.fmx01Ordibehesht,
      CopyFa.fmx01Khordad,
      CopyFa.fmx01Tir,
      CopyFa.fmx01Mordad,
      CopyFa.fmx01Shahrivar,
      CopyFa.fmx01Mehr,
      CopyFa.fmx01Aban,
      CopyFa.fmx01Azar,
      CopyFa.fmx01Dey,
      CopyFa.fmx01Bahman,
      CopyFa.fmx01Esfand,
    ], _namesRow('ماه‌های شمسی'));
  });

  test('FMX-02 = DT-05 weekdays from Saturday, in order', () {
    expect(<String>[
      CopyFa.fmx02Saturday,
      CopyFa.fmx02Sunday,
      CopyFa.fmx02Monday,
      CopyFa.fmx02Tuesday,
      CopyFa.fmx02Wednesday,
      CopyFa.fmx02Thursday,
      CopyFa.fmx02Friday,
    ], _namesRow('روزهای هفته (از شنبه)'));
  });

  test('FMX-03 = DT-05 Gregorian months in Persian, in order', () {
    expect(<String>[
      CopyFa.fmx03January,
      CopyFa.fmx03February,
      CopyFa.fmx03March,
      CopyFa.fmx03April,
      CopyFa.fmx03May,
      CopyFa.fmx03June,
      CopyFa.fmx03July,
      CopyFa.fmx03August,
      CopyFa.fmx03September,
      CopyFa.fmx03October,
      CopyFa.fmx03November,
      CopyFa.fmx03December,
    ], _namesRow('ماه‌های میلادی به فارسی'));
  });

  test('FMX-04 = MN-03 unit labels, in order', () {
    expect(<String>[
      CopyFa.fmx04Rial,
      CopyFa.fmx04Toman,
      CopyFa.fmx04Dollar,
      CopyFa.fmx04Euro,
      CopyFa.fmx04Pound,
      CopyFa.fmx04Dirham,
      CopyFa.fmx04Lira,
    ], _bulletQuotes('MN-03', stop: '؛'));
  });

  test('FMX-05 = MN-04 compact words, in order', () {
    expect(<String>[
      CopyFa.fmx05Thousand,
      CopyFa.fmx05Million,
      CopyFa.fmx05Billion,
    ], _bulletQuotes('MN-04').take(3).toList());
  });

  test('FMX-07 and FMX-08 are whole patterns (KN-03)', () {
    // DT-05 `datetime` vector: «۲ آبان ۱۴۰۵ ساعت ۱۹:۲۵».
    expect(CopyFa.fmx07(date: '۲ آبان ۱۴۰۵', time: '۱۹:۲۵'),
        '۲ آبان ۱۴۰۵ ساعت ۱۹:۲۵');
    // CA-05 `spokenText` example: «منفی ۱۲۵٬۰۰۰ تومان».
    expect(CopyFa.fmx08(amount: '۱۲۵٬۰۰۰ تومان'), 'منفی ۱۲۵٬۰۰۰ تومان');
  });

  test('FMX-09 is the whole CA-05 / NC-09 critical label (KN-03, SE-20)', () {
    expect(CopyFa.fmx09(value: 'منفی ۱۲۵٬۰۰۰ تومان', status: 'بیش از بودجه'),
        'منفی ۱۲۵٬۰۰۰ تومان، بیش از بودجه');
  });

  test('FMX-10 and FMX-11 are the SC-09 joins (KN-03, SE-21)', () {
    // SC-09: parts joined with «؛ », a labelled row as «label: value».
    expect(CopyFa.fmx10(previous: 'موجودی', next: '۱۲۵٬۰۰۰ تومان'),
        'موجودی؛ ۱۲۵٬۰۰۰ تومان');
    expect(CopyFa.fmx11(title: 'درآمد', value: '۲۰٬۰۰۰ تومان'),
        'درآمد: ۲۰٬۰۰۰ تومان');
  });
}
