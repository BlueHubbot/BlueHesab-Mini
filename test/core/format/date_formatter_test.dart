// T-055: DT-05 date and time strings through the injected words
// (ADVISOR_REPLY-012 Action 4, vector half). The fields of 3-7's date row
// (2026-10-24T15:55:00Z in Asia/Tehran = 1405/08/02, Saturday, 19:25) are
// given here; conversion belongs to the central date layer (ADR-UI-004).

import 'package:bluehesab_mini/core/format/date_formatter.dart';
import 'package:bluehesab_mini/core/format/formatter_words.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fa_words.dart';

final FormatterWords w = faWords();

final CalendarDate aban2 = CalendarDate(
  calendar: DisplayCalendar.jalali,
  year: 1405,
  month: 8,
  day: 2,
  weekdayFromSaturday: 0,
);

final ClockTime t1925 = ClockTime(hour: 19, minute: 25);

const DigitSet fa = DigitSet.persian;

void main() {
  group('3-7 date row / DT-05 patterns', () {
    test('date-numeric = 1405/08/02', () {
      expect(formatDateNumeric(aban2, digits: fa),
          '\u06F1\u06F4\u06F0\u06F5/\u06F0\u06F8/\u06F0\u06F2');
    });

    test('date-short = 2 Aban', () {
      expect(formatDateShort(aban2, digits: fa, words: w), '\u06F2 آبان');
    });

    test('date-long = 2 Aban 1405', () {
      expect(formatDateLong(aban2, digits: fa, words: w),
          '\u06F2 آبان \u06F1\u06F4\u06F0\u06F5');
    });

    test('date-weekday = Saturday 2 Aban', () {
      expect(formatDateWeekday(aban2, digits: fa, words: w), 'شنبه \u06F2 آبان');
    });

    test('time = 19:25', () {
      expect(formatTime(t1925, digits: fa), '\u06F1\u06F9:\u06F2\u06F5');
    });

    test('datetime = 2 Aban 1405 sa\'at 19:25 (FMX-07)', () {
      expect(formatDateTime(aban2, t1925, digits: fa, words: w),
          '\u06F2 آبان \u06F1\u06F4\u06F0\u06F5 ساعت \u06F1\u06F9:\u06F2\u06F5');
    });
  });

  group('details', () {
    test('Latin digits and zero padding', () {
      final CalendarDate d = CalendarDate(
          calendar: DisplayCalendar.jalali,
          year: 1405,
          month: 1,
          day: 1,
          weekdayFromSaturday: 0); // 2026-03-21 is a Saturday.
      expect(formatDateNumeric(d, digits: DigitSet.latin), '1405/01/01');
      expect(formatTime(ClockTime(hour: 0, minute: 5), digits: DigitSet.latin),
          '00:05');
      expect(formatDateWeekday(d, digits: DigitSet.latin, words: w),
          'شنبه 1 فروردین');
    });

    test('Gregorian calendar uses FMX-03', () {
      final CalendarDate d = CalendarDate(
          calendar: DisplayCalendar.gregorian,
          year: 2026,
          month: 10,
          day: 24,
          weekdayFromSaturday: 0);
      expect(formatDateLong(d, digits: DigitSet.latin, words: w),
          '24 اکتبر 2026');
    });

    test('relative: today, yesterday, tomorrow, else short or long', () {
      String rel(int offset, {bool sameYear = true}) => formatRelativeDay(aban2,
          dayOffset: offset, sameYear: sameYear, digits: fa, words: w);
      expect(rel(0), 'امروز');
      expect(rel(-1), 'دیروز');
      expect(rel(1), 'فردا');
      expect(rel(2), '\u06F2 آبان');
      expect(rel(-30, sameYear: false), '\u06F2 آبان \u06F1\u06F4\u06F0\u06F5');
    });

    test('fields out of range are rejected', () {
      expect(
          () => CalendarDate(
              calendar: DisplayCalendar.jalali,
              year: 1405,
              month: 13,
              day: 1,
              weekdayFromSaturday: 0),
          throwsRangeError);
      expect(() => ClockTime(hour: 24, minute: 0), throwsRangeError);
    });
  });
}
