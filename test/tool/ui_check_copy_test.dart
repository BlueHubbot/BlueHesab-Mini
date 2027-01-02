// Tool tests of the `copy` stage (T-050; KN-01, KN-02, TN-12, MC-21) and
// its destination titles (T-107; KN-01, ND-03, table 5-1); NVX keys (T-112).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/ui_check/src/copy_stage.dart';
import '../../tool/ui_check/ui_check.dart';

List<int> _sourceBytes() => File(copySourcePath).readAsBytesSync();
String _spec() => File(copySpecPath).readAsStringSync();
String _navSpec() => File(copyNavSpecPath).readAsStringSync();

/// Key file object of the repository, decoded.
Map<String, Object?> _sourceJson() =>
    jsonDecode(utf8.decode(_sourceBytes())) as Map<String, Object?>;

/// Runs the stage on a key file built from [json]; the generated file is a
/// fresh generation of the same keys unless [generated] is given.
CopyResult _run(Map<String, Object?> json,
    {String? spec, String? navSpec, String? generated}) {
  final List<int> bytes = utf8.encode(jsonEncode(json));
  String fresh = '';
  final CopySource? parsed = parseCopySource(bytes, <String>[]);
  if (parsed != null) {
    fresh = generateCopyCatalog(parsed.entries);
  }
  return runCopyStage(
    sourceBytes: bytes,
    specText: spec ?? _spec(),
    generatedBytes: utf8.encode(generated ?? fresh),
    navSpecText: navSpec ?? _navSpec(),
  );
}

/// The repository key file with [edit] applied to its `keys` object.
Map<String, Object?> _withKeys(void Function(Map<String, Object?> keys) edit) {
  final Map<String, Object?> json = _sourceJson();
  final Map<String, Object?> keys =
      Map<String, Object?>.of(json['keys']! as Map<String, Object?>);
  edit(keys);
  return <String, Object?>{'meta': json['meta'], 'keys': keys};
}

void _expectRule(CopyResult r, String rule, String needle) {
  expect(r.passed, isFalse, reason: r.report.join('\n'));
  expect(
    r.findings.any((String f) => f.startsWith(rule) && f.contains(needle)),
    isTrue,
    reason: 'expected a $rule finding containing "$needle", got:\n'
        '${r.findings.join('\n')}',
  );
}

void main() {
  test('the repository catalog passes: 96 keys (24 HMX, 49 FMX, 3 NVX, '
      '20 nav), '
      'generated file fresh', () {
    final CopyResult r = runCopyStage(
      sourceBytes: _sourceBytes(),
      specText: _spec(),
      generatedBytes: File(copyGeneratedPath).readAsBytesSync(),
      navSpecText: _navSpec(),
    );
    expect(r.findings, isEmpty, reason: r.report.join('\n'));
    expect(r.keyCount, 96);
    expect(r.report.first, contains('families HMX, FMX, NVX'));
    expect(r.report.first, contains('20 destination title key(s) for 10 '
        'row(s) of table 5-1'));
  });

  group('destination titles (T-107; KN-01, ND-03, table 5-1)', () {
    test('table 5-1 is read from section 5-1 only, ten rows in order', () {
      final Map<String, DestinationTitles> rows =
          parseDestinationRows(_navSpec());
      expect(rows.keys.toList(), <String>[
        'home', 'accounting', 'budget', 'tasks', 'health', 'car', 'markets',
        'assistant', 'reports', 'settings',
      ]);
      // The SB-02 group table (`finance`, `life`, …) is not read.
      expect(rows.containsKey('finance'), isFalse);
      expect(rows['budget']!.short, 'بودجه');
    });

    test('the catalog has both keys of every 5-1 row with the cell texts, '
        'in catalog order', () {
      final Map<String, DestinationTitles> rows =
          parseDestinationRows(_navSpec());
      final Map<String, Object?> keys =
          _sourceJson()['keys']! as Map<String, Object?>;
      final List<String> navKeys =
          keys.keys.where((String k) => k.startsWith('nav.')).toList();
      expect(navKeys, <String>[
        for (final String id in rows.keys) ...<String>[
          'nav.$id.title',
          'nav.$id.short',
        ],
      ]);
      rows.forEach((String id, DestinationTitles t) {
        expect(keys['nav.$id.title'], t.title, reason: id);
        expect(keys['nav.$id.short'], t.short, reason: id);
        expect(shortTitleLength(t.short), lessThanOrEqualTo(9), reason: id);
      });
    });

    test('generated accessor (KN-06): nav.budget.title → navBudgetTitle', () {
      final CopySource s = parseCopySource(_sourceBytes(), <String>[])!;
      final String g = generateCopyCatalog(s.entries);
      expect(g, contains('  /// 5-1 · `nav.budget.title`\n'
          "  static const String navBudgetTitle = 'بودجه و اهداف مالی';"));
      expect(g, contains('static const String navReportsShort = '));
      expect(identifierOf('nav.settings.short'), 'navSettingsShort');
    });

    test('ND-03 length ignores ZWNJ', () {
      expect(shortTitleLength('گزارش\u200Cها'), 7);
      expect(shortTitleLength('حسابداری'), 8);
    });

    test('negative: text differs from the 5-1 cell', () {
      _expectRule(
          _run(_withKeys(
              (Map<String, Object?> k) => k['nav.budget.short'] = 'بودجه‌ها')),
          'ND-03',
          'is not the table 5-1 cell «بودجه»');
    });

    test('negative: unknown destination id', () {
      _expectRule(
          _run(_withKeys((Map<String, Object?> k) => k['nav.boat.title'] = 'قایق')),
          'ND-03',
          'destination `boat` is not a row of table 5-1');
    });

    test('negative: suffix other than title/short', () {
      _expectRule(
          _run(_withKeys(
              (Map<String, Object?> k) => k['nav.budget.label'] = 'بودجه')),
          'KN-01',
          '`nav.budget.label` is not `nav.<id>.title`');
    });

    test('negative: a 5-1 row without its key (MC-21)', () {
      _expectRule(
          _run(_withKeys((Map<String, Object?> k) => k.remove('nav.car.short'))),
          'MC-21',
          'row `car`: key `nav.car.short` is missing');
    });

    test('negative: short title longer than 9 characters (ND-03)', () {
      const String long = 'خودروی شخصی';
      final String spec = _navSpec().replaceFirst(
          '| `car` | خودرو | خودرو |', '| `car` | خودرو | $long |');
      expect(spec, isNot(_navSpec()));
      final CopyResult r = _run(
          _withKeys((Map<String, Object?> k) => k['nav.car.short'] = long),
          navSpec: spec);
      _expectRule(r, 'ND-03', 'short title has 11 characters without ZWNJ');
      expect(r.findings.length, 1, reason: r.findings.join('\n'));
    });

    test('negative: parameter in a destination title (KN-02)', () {
      _expectRule(
          _run(_withKeys(
              (Map<String, Object?> k) => k['nav.home.title'] = 'خانه {name}')),
          'KN-02',
          'a destination title has no parameter');
    });

    test('negative: section 5 missing', () {
      final CopyResult r = runCopyStage(
        sourceBytes: _sourceBytes(),
        specText: _spec(),
        generatedBytes: File(copyGeneratedPath).readAsBytesSync(),
      );
      _expectRule(r, 'ND-03', '$copyNavSpecPath not found');
    });
  });

  test('cli: `copy` exits 0 on the repository', () {
    final StringBuffer out = StringBuffer();
    expect(runCli(<String>['copy'], out, StringBuffer()), 0,
        reason: out.toString());
    expect(out.toString(), contains('copy: PASS'));
  });

  test('generation is deterministic and maps parameters (KN-02, KN-06)', () {
    final CopySource s = parseCopySource(_sourceBytes(), <String>[])!;
    final String a = generateCopyCatalog(s.entries);
    expect(generateCopyCatalog(s.entries), a);
    expect(a, contains('static String hmx03MoreCurrencies({required String n})'));
    // KN-02 `{تاریخ}` ← `date` (T-054, SE-19).
    expect(a,
        contains('static String fmx07({required String date, required String time})'));
    expect(
        a,
        contains('static String hmx08Less('
            '{required String n, required String month})'));
    expect(a, contains('static const String hmx01Budget = '));
    // KN-02 `{مقدار}` ← `value`, `{وضعیت}` ← `status` (T-058, SE-20).
    expect(
        a,
        contains('static String fmx09('
            '{required String value, required String status})'));
    expect(paramNamesFa['value'], 'مقدار');
    expect(paramNamesFa['status'], 'وضعیت');
    // KN-02 `{قبلی}` ← `previous`, `{بعدی}` ← `next` (T-060, SE-21).
    expect(
        a,
        contains('static String fmx10('
            '{required String previous, required String next})'));
    expect(
        a,
        contains('static String fmx11('
            '{required String title, required String value})'));
    expect(paramNamesFa['previous'], 'قبلی');
    expect(paramNamesFa['next'], 'بعدی');
  });

  test('literal escaping of quote, backslash and dollar', () {
    final String g = generateCopyCatalog(<CopyEntry>[
      CopyEntry('hmx.01.x', r"a'b\c$d {n}"),
    ]);
    expect(g, contains(r"'a\'b\\c\$d ${n}'"));
  });

  group('negative controls', () {
    test('KN-01: bad key format', () {
      _expectRule(_run(_withKeys((Map<String, Object?> k) => k['hmx.1'] = 'x')),
          'KN-01', '`hmx.1`');
    });

    test('KN-01: family not listed', () {
      _expectRule(
          _run(_withKeys(
              (Map<String, Object?> k) => k['dmx.09'] = 'ماژول {name} فعال شد.')),
          'KN-01',
          'family DMX');
    });

    test('KN-01: a row with several texts needs a suffix', () {
      _expectRule(
          _run(_withKeys((Map<String, Object?> k) {
            k.remove('hmx.02.title');
            k['hmx.02'] = 'امروز';
          })),
          'KN-01',
          'semantic suffix');
    });

    test('KN-02: unknown parameter', () {
      _expectRule(
          _run(_withKeys(
              (Map<String, Object?> k) => k['hmx.03.moreCurrencies'] = '+{count} ارز دیگر')),
          'KN-02',
          '{count}');
    });

    test('TN-12 الف: text not in its row', () {
      _expectRule(
          _run(_withKeys(
              (Map<String, Object?> k) => k['hmx.02.title'] = 'امروزِ شما')),
          'TN-12',
          'is not a text of row HMX-02');
    });

    test('MC-21: a row text without key', () {
      _expectRule(
          _run(_withKeys((Map<String, Object?> k) => k.remove('hmx.07'))),
          'MC-21',
          'row HMX-07');
    });

    test('MC-21: stale generated file', () {
      _expectRule(_run(_sourceJson(), generated: '// stale\n'), 'MC-21',
          'differs from a fresh generation at line 1');
    });

    test('MC-21: missing generated file', () {
      final CopyResult r = runCopyStage(
        sourceBytes: _sourceBytes(),
        specText: _spec(),
        generatedBytes: null,
        navSpecText: _navSpec(),
      );
      _expectRule(r, 'MC-21', 'is missing');
    });

    test('TN-12 ب samples', () {
      final Map<String, String> bad = <String, String>{
        'امروز!': '«!»',
        'امروز...': '«...»',
        'هز\u064Aنه': 'Arabic yeh',
        '\u0643ل': 'Arabic kaf',
        'روز 2': 'digit',
        'روز \u0662': 'digit',
        'امروز .': 'space before',
        'امروز \u{1F600}': 'emoji',
        'حسابها': 'ZWNJ',
        'هزینه ی این ماه': 'ZWNJ',
      };
      bad.forEach((String text, String why) {
        final List<String> f = styleFindings('hmx.99', text);
        expect(f.any((String s) => s.contains(why)), isTrue,
            reason: '«$text» should fail with "$why", got $f');
      });
      for (final String ok in <String>[
        'هزینه‌ی این ماه',
        '{n}٪ کمتر از {month}',
        'آخرین قیمت: {time}',
        'برای دیدن موجودی، اولین حساب خود را بسازید.',
      ]) {
        expect(styleFindings('hmx.99', ok), isEmpty, reason: ok);
      }
    });

    test('KN-01 (SE-18): two distinct keys with the same identifier', () {
      // `hmx.03-label` breaks the format too; the identifier check runs on
      // every key first, so the clash is still reported.
      _expectRule(
          _run(_withKeys(
              (Map<String, Object?> k) => k['hmx.03-label'] = 'موجودی کل')),
          'KN-01',
          'give the same identifier `hmx03Label`');
      final List<String> f = identifierFindings(<CopyEntry>[
        CopyEntry('hmx.03.label', 'x'),
        CopyEntry('hmx-03.label', 'y'),
      ]);
      expect(f.single, contains('`hmx.03.label` and `hmx-03.label`'));
    });

    test('KN-01 (SE-18): identifier is not a valid Dart identifier', () {
      for (final String key in <String>['03.x', '-', 'if', 'hmx.03.a_b']) {
        final List<String> f =
            identifierFindings(<CopyEntry>[CopyEntry(key, 'x')]);
        expect(f.single, contains('is not a valid Dart identifier'),
            reason: key);
      }
      _expectRule(
          _run(_withKeys((Map<String, Object?> k) => k['03.x'] = 'x')),
          'KN-01',
          'identifier `03X` is not a valid Dart identifier');
    });

    test('KN-01 (SE-18): every repository key gives a distinct valid '
        'identifier', () {
      final CopySource s = parseCopySource(_sourceBytes(), <String>[])!;
      expect(identifierFindings(s.entries), isEmpty);
      final Set<String> ids =
          s.entries.map((CopyEntry e) => e.identifier).toSet();
      expect(ids.length, s.entries.length);
      expect(identifierOf('hmx.03.moreCurrencies'), 'hmx03MoreCurrencies');
    });

    test('spec rows: only the last cell counts', () {
      final Map<String, List<String>> rows = parseSpecRows(
          '| HMX-99 | جا با «الف» | «ب»؛ «پ» |\n| not a row |\n');
      expect(rows['HMX-99'], <String>['ب', 'پ']);
      expect(rows.length, 1);
    });
  });
}
