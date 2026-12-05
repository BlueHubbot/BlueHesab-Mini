// T-055: FormatterWords construction and the core ↔ design boundary
// (ADVISOR_REPLY-012 refinement 1: lib/core never imports lib/design).

import 'dart:io';

import 'package:bluehesab_mini/core/format/formatter_words.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fa_words.dart';

FormatterWords build({int months = 12, int weekdays = 7}) => FormatterWords(
      jalaliMonths: List<String>.filled(months, 'm'),
      weekdaysFromSaturday: List<String>.filled(weekdays, 'd'),
      gregorianMonths: List<String>.filled(12, 'g'),
      rial: 'r',
      toman: 't',
      dollar: 'usd',
      euro: 'eur',
      pound: 'gbp',
      dirham: 'aed',
      lira: 'try',
      thousand: 'k',
      million: 'M',
      billion: 'B',
      today: '0',
      yesterday: '-1',
      tomorrow: '+1',
      dateTime: ({required String date, required String time}) =>
          '$date @ $time',
      negativeSpoken: ({required String amount}) => '- $amount',
      statusSpoken: ({required String value, required String status}) =>
          '$value / $status',
    );

void main() {
  test('list lengths are checked (FMX-01 12, FMX-02 7, FMX-03 12)', () {
    expect(build, returnsNormally);
    expect(() => build(months: 11), throwsArgumentError);
    expect(() => build(weekdays: 8), throwsArgumentError);
  });

  test('lists are unmodifiable', () {
    expect(() => build().jalaliMonths[0] = 'x', throwsUnsupportedError);
  });

  test('the catalog-built words fill the whole patterns (KN-03)', () {
    final FormatterWords w = faWords();
    expect(w.dateTime(date: 'D', time: 'T'), 'D ساعت T');
    expect(w.negativeSpoken(amount: 'A'), 'منفی A');
    expect(w.statusSpoken(value: 'V', status: 'S'), 'V، S');
  });

  test('lib/core imports nothing from lib/design', () {
    final List<String> offenders = <String>[];
    for (final FileSystemEntity f
        in Directory('lib/core').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) {
        continue;
      }
      final List<String> lines = f.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String l = lines[i].trim();
        if ((l.startsWith('import ') || l.startsWith('export ')) &&
            l.contains('design/')) {
          offenders.add('${f.path}:${i + 1}: $l');
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
