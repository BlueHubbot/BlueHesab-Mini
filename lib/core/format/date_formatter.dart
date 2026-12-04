// T-055: the DT-05 date and time strings from calendar fields
// (ADVISOR_REPLY-012 Actions 3 and 4; FMX-01, FMX-02, FMX-03, FMX-06, FMX-07).
//
// This file only writes fields it is given. Calendar arithmetic — Gregorian ↔
// Jalali conversion, leap years, month lengths, adding months, time zones and
// the day offset from today — belongs to the central date layer (DT-05,
// ADR-UI-004), which produces [CalendarDate] and [ClockTime]. Words come
// from an injected [FormatterWords] (no Persian literal here, MC-17).
import 'formatter_words.dart';
import 'number_formatter.dart';

/// The display calendar (DT-02).
enum DisplayCalendar { jalali, gregorian }

/// A day already expressed in [calendar]: [month] 1…12, [day] 1…31,
/// [weekdayFromSaturday] 0 (Saturday) … 6 (Friday) (DT-03).
final class CalendarDate {
  CalendarDate({
    required this.calendar,
    required this.year,
    required this.month,
    required this.day,
    required this.weekdayFromSaturday,
  }) {
    _check(year, 1, 9999, 'year');
    _check(month, 1, 12, 'month');
    _check(day, 1, 31, 'day');
    _check(weekdayFromSaturday, 0, 6, 'weekdayFromSaturday');
  }

  final DisplayCalendar calendar;
  final int year;
  final int month;
  final int day;
  final int weekdayFromSaturday;
}

/// A wall-clock time: [hour] 0…23, [minute] 0…59 (24-hour, DT-05 `time`).
final class ClockTime {
  ClockTime({required this.hour, required this.minute}) {
    _check(hour, 0, 23, 'hour');
    _check(minute, 0, 59, 'minute');
  }

  final int hour;
  final int minute;
}

/// `date-numeric`: `yyyy/MM/dd` (e.g. ۱۴۰۵/۰۸/۰۲).
String formatDateNumeric(CalendarDate date, {required DigitSet digits}) =>
    localizeDigits(
        '${_pad(date.year, 4)}/${_pad(date.month, 2)}/${_pad(date.day, 2)}',
        digits);

/// `date-short`: `d MMMM` (e.g. ۲ آبان).
String formatDateShort(
  CalendarDate date, {
  required DigitSet digits,
  required FormatterWords words,
}) =>
    '${localizeDigits('${date.day}', digits)} ${_monthName(date, words)}';

/// `date-long`: `d MMMM yyyy` (e.g. ۲ آبان ۱۴۰۵).
String formatDateLong(
  CalendarDate date, {
  required DigitSet digits,
  required FormatterWords words,
}) =>
    '${formatDateShort(date, digits: digits, words: words)} '
    '${localizeDigits('${date.year}', digits)}';

/// `date-weekday`: `EEEE d MMMM` (e.g. شنبه ۲ آبان).
String formatDateWeekday(
  CalendarDate date, {
  required DigitSet digits,
  required FormatterWords words,
}) =>
    '${words.weekdaysFromSaturday[date.weekdayFromSaturday]} '
    '${formatDateShort(date, digits: digits, words: words)}';

/// `time`: `HH:mm`, 24-hour, no AM/PM (e.g. ۱۹:۲۵).
String formatTime(ClockTime time, {required DigitSet digits}) =>
    localizeDigits('${_pad(time.hour, 2)}:${_pad(time.minute, 2)}', digits);

/// `datetime`: the FMX-07 pattern filled with `date-long` and `time`
/// (e.g. ۲ آبان ۱۴۰۵ ساعت ۱۹:۲۵).
String formatDateTime(
  CalendarDate date,
  ClockTime time, {
  required DigitSet digits,
  required FormatterWords words,
}) =>
    words.dateTime(
      date: formatDateLong(date, digits: digits, words: words),
      time: formatTime(time, digits: digits),
    );

/// The DT-05 relative form: the FMX-06 word when [dayOffset] (days from
/// today, computed by the date layer) is −1, 0 or +1; otherwise `date-short`
/// when [sameYear] (the same year as today in the display calendar), else
/// `date-long`.
String formatRelativeDay(
  CalendarDate date, {
  required int dayOffset,
  required bool sameYear,
  required DigitSet digits,
  required FormatterWords words,
}) =>
    switch (dayOffset) {
      -1 => words.yesterday,
      0 => words.today,
      1 => words.tomorrow,
      _ => sameYear
          ? formatDateShort(date, digits: digits, words: words)
          : formatDateLong(date, digits: digits, words: words),
    };

String _monthName(CalendarDate date, FormatterWords words) =>
    switch (date.calendar) {
      DisplayCalendar.jalali => words.jalaliMonths[date.month - 1],
      DisplayCalendar.gregorian => words.gregorianMonths[date.month - 1],
    };

String _pad(int value, int width) => '$value'.padLeft(width, '0');

void _check(int value, int min, int max, String name) {
  if (value < min || value > max) {
    throw RangeError.range(value, min, max, name);
  }
}
