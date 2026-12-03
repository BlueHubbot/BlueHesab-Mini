// T-053: section 3-8 vectors and one test per step of normalizeForSearch.
// Strings are built from \u escapes so every code point is explicit.

import 'dart:io';

import 'package:bluehesab_mini/core/text/search_normalize.dart';
import 'package:flutter_test/flutter_test.dart';

/// Both sides normalise to the same text (3-8: one function on query and
/// indexed text).
void expectMatch(String a, String b) {
  expect(normalizeForSearch(a), normalizeForSearch(b),
      reason: '${_cp(a)} vs ${_cp(b)}');
}

String _cp(String s) =>
    s.runes.map((int r) => 'U+${r.toRadixString(16).toUpperCase()}').join(' ');

void main() {
  group('3-8 vectors', () {
    test('Arabic kaf book = Persian keheh book', () {
      expectMatch('كتاب', 'کتاب');
    });

    test('Ali with Arabic yeh = Ali with Persian yeh', () {
      expectMatch('علي', 'علی');
    });

    test('123 in Persian, Latin and Arabic-Indic digits', () {
      expectMatch('۱۲۳', '123');
      expectMatch('۱۲۳', '١٢٣');
      expect(normalizeForSearch('۱۲۳'), '123');
    });

    test('mi-shavad with ZWNJ = without', () {
      expectMatch('می‌شود',
          'میشود');
    });

    test('salam with fatha = without', () {
      expectMatch('سَلام', 'سلام');
    });

    test('Snapp = snapp', () {
      expectMatch('Snapp', 'snapp');
      expect(normalizeForSearch('Snapp'), 'snapp');
    });
  });

  group('steps, exact output', () {
    test('1: yeh, alef maksura, kaf, teh marbuta', () {
      expect(normalizeForSearch('يىكة'),
          'ییکه');
    });

    test('2: alef forms to bare alef', () {
      expect(normalizeForSearch('آأإٱ'),
          'اااا');
    });

    test('3: every Persian and Arabic-Indic digit', () {
      expect(
          normalizeForSearch(String.fromCharCodes(
              <int>[for (int i = 0; i < 10; i++) 0x06F0 + i])),
          '0123456789');
      expect(
          normalizeForSearch(String.fromCharCodes(
              <int>[for (int i = 0; i < 10; i++) 0x0660 + i])),
          '0123456789');
    });

    test('4: tatweel and every mark U+064B…U+065F and U+0670 removed', () {
      final String marks = String.fromCharCodes(<int>[
        0x0640,
        for (int c = 0x064B; c <= 0x065F; c++) c,
        0x0670,
      ]);
      expect(normalizeForSearch('ا${marks}ب'), 'اب');
    });

    test('4 after 2: decomposed alef + madda is bare alef', () {
      expect(normalizeForSearch('آ'), 'ا');
    });

    test('5: ZWNJ and ZWJ removed', () {
      expect(normalizeForSearch('a‌b‍c'), 'abc');
    });

    test('6: white space runs, ends, NBSP; Latin lower case only', () {
      expect(normalizeForSearch('  A  \t B 　c  '), 'a b c');
      expect(normalizeForSearch(' '), '');
      expect(normalizeForSearch(''), '');
      expect(normalizeForSearch('ÉCOLE'), 'école');
      // Greek capital alpha is not Latin: unchanged.
      expect(normalizeForSearch('Α'), 'Α');
    });
  });

  test('the input string is not changed (3-8)', () {
    const String stored = 'كتاب Snapp';
    final String copy = String.fromCharCodes(stored.runes);
    normalizeForSearch(stored);
    expect(stored, copy);
  });

  test('normaliser source has no floating-point type (MN-01)', () {
    final String src =
        File('lib/core/text/search_normalize.dart').readAsStringSync();
    expect(RegExp(r'\bdouble\b').hasMatch(src), isFalse);
  });
}
