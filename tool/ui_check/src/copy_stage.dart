// The `copy` stage of ui_check (T-050): copy catalog v0 for section 9.
//
// Source: design/copy/copy_fa.json (Persian is the reference language,
// KN-05). Output: lib/design/copy/copy_catalog.g.dart, the typed accessor of
// KN-06 and the "generated catalog" of MC-17's allowed-in column.
//
// Checks (each finding names its rule):
// - KN-01 key format `<family>.<NN>[.<suffix>]`, family listed in
//   `meta.families`, a key without suffix only for a row with one text;
// - KN-01 identifier rule (SE-18, ADVISOR_REPLY-011): every key gives a
//   valid Dart identifier and no two keys give the same one; checked on
//   every key, before the format check;
// - KN-02 parameters are the Latin names of the KN-02 list;
// - TN-12 الف: the text, with parameters mapped back to their Persian names,
//   is one «…» text of the row with the same ID in table 9-4;
// - MC-21 (partial): every «…» text of a listed family's row has a key;
// - TN-12 ب (subset): no «!», «...», Arabic yeh/kaf, Latin or Arabic-Indic
//   digits, space before punctuation, emoji, or WR-01 sample words without
//   ZWNJ;
// - the committed generated file equals a fresh generation (as MC-02).
// Not checked in v0: consumers of keys and rows, TN-12 پ/ت/ج/چ, other
// languages (T-050 packet).

import 'dart:convert';

import 'generator.dart' show camel;

/// Repository path of the Persian key file.
const String copySourcePath = 'design/copy/copy_fa.json';

/// Repository path of the generated accessor.
const String copyGeneratedPath = 'lib/design/copy/copy_catalog.g.dart';

/// Repository path of section 9 (tables 9-4).
const String copySpecPath = 'docs/design/ui-spec/09-tone-and-copy.md';

/// KN-02: Latin parameter name in the key file to the Persian name used in
/// the tables of section 9.
const Map<String, String> paramNamesFa = <String, String>{
  'title': 'عنوان',
  'name': 'نام',
  'amount': 'مبلغ',
  'from': 'مبدأ',
  'to': 'مقصد',
  'time': 'زمان',
  'month': 'ماه',
  'date': 'تاریخ',
  'value': 'مقدار',
  'status': 'وضعیت',
  'previous': 'قبلی',
  'next': 'بعدی',
  'n': 'n',
  'm': 'm',
};

/// WR-01 sample words (TN-12 ب) written without their mandatory ZWNJ.
const List<String> _missingZwnj = <String>[
  'می شود',
  'میشود',
  'حساب ها',
  'حسابها',
  'هزینه ی این ماه',
  'هزینهی این ماه',
  'ماژول ها',
  'ماژولها',
];

final RegExp _keyFormat =
    RegExp(r'^([a-z]+)\.(\d{2})(?:\.([a-z][A-Za-z0-9]*))?$');
final RegExp _paramPattern = RegExp(r'\{([^{}]*)\}');
final RegExp _quoted = RegExp('«([^»]*)»');
final RegExp _rowId = RegExp(r'^[A-Z]+-\d{2}$');
final RegExp _badDigits = RegExp('[0-9\u0660-\u0669]');
final RegExp _spaceBeforePunct = RegExp('\\s[\u060C\u061B\u061F.!]');
final RegExp _lowerCamelIdentifier = RegExp(r'^[a-z][A-Za-z0-9]*$');

/// Dart reserved words; none may be a generated identifier.
const Set<String> _reservedWords = <String>{
  'assert', 'break', 'case', 'catch', 'class', 'const', 'continue',
  'default', 'do', 'else', 'enum', 'extends', 'false', 'final', 'finally',
  'for', 'if', 'in', 'is', 'new', 'null', 'rethrow', 'return', 'super',
  'switch', 'this', 'throw', 'true', 'try', 'var', 'void', 'while', 'with',
};

/// KN-01 key to its Dart identifier (SE-18): the lowerCamelCase of the key
/// by the token generator's `camel()`; empty when the key has no part.
String identifierOf(String key) =>
    key.split(RegExp(r'[-.]')).every((String p) => p.isEmpty)
        ? ''
        : camel(key);

/// KN-01 identifier findings (SE-18, ADVISOR_REPLY-011 Action 2): an
/// identifier that is not a valid lowerCamelCase Dart identifier, and two
/// distinct keys that give the same identifier.
List<String> identifierFindings(List<CopyEntry> entries) {
  final List<String> out = <String>[];
  final Map<String, String> seen = <String, String>{};
  for (final CopyEntry e in entries) {
    final String id = e.identifier;
    if (!_lowerCamelIdentifier.hasMatch(id) || _reservedWords.contains(id)) {
      out.add('KN-01 key `${e.key}`: identifier `$id` is not a valid Dart '
          'identifier (SE-18)');
      continue;
    }
    final String? clash = seen[id];
    if (clash != null) {
      out.add('KN-01 keys `$clash` and `${e.key}` give the same identifier '
          '`$id` (SE-18)');
    } else {
      seen[id] = e.key;
    }
  }
  return out;
}

/// One key of the catalog.
class CopyEntry {
  CopyEntry(this.key, this.text);

  /// KN-01 key, e.g. `hmx.03.moreCurrencies`.
  final String key;

  /// Text with KN-02 Latin parameters, e.g. `+{n} ارز دیگر`.
  final String text;

  /// Row ID of table 9-4, e.g. `HMX-03`.
  String get id {
    final List<String> parts = key.split('.');
    return '${parts[0].toUpperCase()}-${parts[1]}';
  }

  /// Family in upper case, e.g. `HMX`.
  String get family => key.split('.').first.toUpperCase();

  /// True when the key has a semantic suffix.
  bool get hasSuffix => key.split('.').length == 3;

  /// Dart identifier (KN-01 mapping, SE-18).
  String get identifier => identifierOf(key);

  /// Parameters in order of first appearance.
  List<String> get params {
    final List<String> out = <String>[];
    for (final RegExpMatch m in _paramPattern.allMatches(text)) {
      final String p = m.group(1)!;
      if (!out.contains(p)) {
        out.add(p);
      }
    }
    return out;
  }

  /// Text as written in the tables of section 9 (Persian parameter names).
  String get specText => text.replaceAllMapped(_paramPattern,
      (Match m) => '{${paramNamesFa[m.group(1)!] ?? m.group(1)!}}');
}

/// Parsed key file.
class CopySource {
  CopySource(this.families, this.entries);

  /// Families covered by the key file (`meta.families`).
  final List<String> families;

  /// Keys in file order.
  final List<CopyEntry> entries;
}

/// Result of the copy stage.
class CopyResult {
  CopyResult(this.findings, this.report, this.keyCount);

  /// One line per failure, each starting with its rule ID.
  final List<String> findings;

  /// Human-readable report lines.
  final List<String> report;

  /// Number of keys read from the key file.
  final int keyCount;

  /// True when there is no finding.
  bool get passed => findings.isEmpty;
}

/// Parses [bytes] of the key file; structural problems go to [findings] and
/// give null.
CopySource? parseCopySource(List<int> bytes, List<String> findings) {
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(bytes));
  } on FormatException catch (e) {
    findings.add('KN-01 $copySourcePath is not valid UTF-8 JSON: ${e.message}');
    return null;
  }
  if (decoded is! Map<String, Object?>) {
    findings.add('KN-01 $copySourcePath must be a JSON object');
    return null;
  }
  final Object? meta = decoded['meta'];
  final Object? keys = decoded['keys'];
  if (meta is! Map<String, Object?> || keys is! Map<String, Object?>) {
    findings.add('KN-01 $copySourcePath needs the objects `meta` and `keys`');
    return null;
  }
  final Object? fams = meta['families'];
  if (fams is! List<Object?> || fams.any((Object? f) => f is! String)) {
    findings.add('KN-01 `meta.families` must be a list of family names');
    return null;
  }
  final List<String> families = fams.cast<String>();
  final List<CopyEntry> entries = <CopyEntry>[];
  for (final MapEntry<String, Object?> e in keys.entries) {
    final Object? v = e.value;
    if (v is! String || v.isEmpty) {
      findings.add('KN-01 key `${e.key}` must have a non-empty string text');
      continue;
    }
    entries.add(CopyEntry(e.key, v));
  }
  return CopySource(families, entries);
}

/// Rows of tables 9-4 in [specText]: row ID to its «…» texts (last cell).
Map<String, List<String>> parseSpecRows(String specText) {
  final Map<String, List<String>> rows = <String, List<String>>{};
  for (final String raw in const LineSplitter().convert(specText)) {
    final String line = raw.trim();
    if (line.length < 2 || !line.startsWith('|') || !line.endsWith('|')) {
      continue;
    }
    final List<String> cells = line
        .substring(1, line.length - 1)
        .split('|')
        .map((String c) => c.trim())
        .toList();
    if (cells.length < 2 || !_rowId.hasMatch(cells.first)) {
      continue;
    }
    rows[cells.first] = _quoted
        .allMatches(cells.last)
        .map((RegExpMatch m) => m.group(1)!)
        .toList();
  }
  return rows;
}

/// TN-12 ب subset for one text.
List<String> styleFindings(String key, String text) {
  final List<String> out = <String>[];
  void bad(String why) => out.add('TN-12 `$key`: $why');
  if (text.contains('!')) {
    bad('contains «!»');
  }
  if (text.contains('...')) {
    bad('contains «...»');
  }
  if (text.contains('\u064A')) {
    bad('Arabic yeh (U+064A) instead of «ی»');
  }
  if (text.contains('\u0643')) {
    bad('Arabic kaf (U+0643) instead of «ک»');
  }
  if (_badDigits.hasMatch(text)) {
    bad('Latin or Arabic-Indic digit in a fixed text');
  }
  if (_spaceBeforePunct.hasMatch(text)) {
    bad('space before a punctuation mark');
  }
  for (final int r in text.runes) {
    if ((r >= 0x1F000 && r <= 0x1FAFF) || (r >= 0x2600 && r <= 0x27BF)) {
      bad('emoji U+${r.toRadixString(16).toUpperCase()}');
      break;
    }
  }
  for (final String w in _missingZwnj) {
    if (text.contains(w)) {
      bad('«$w» needs ZWNJ (WR-01)');
    }
  }
  return out;
}

/// Dart single-quoted literal of [text]; `{p}` becomes `${p}`.
String _dartLiteral(String text) {
  final String escaped = text
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$');
  final String body = escaped.replaceAllMapped(
      _paramPattern, (Match m) => '\${${m.group(1)!}}');
  return "'$body'";
}

/// The generated accessor for [entries]; deterministic (same input, same
/// bytes).
String generateCopyCatalog(List<CopyEntry> entries) {
  final StringBuffer b = StringBuffer()
    ..writeln('// GENERATED FILE. Do not edit by hand: change $copySourcePath')
    ..writeln('// and run `dart run tool/ui_check/ui_check.dart copy-gen` (T-050).')
    ..writeln('//')
    ..writeln('// Persian copy catalog v0 (section 9, tables 9-4; KN-01…KN-06).')
    ..writeln('// Every text equals a quoted text of its row in')
    ..writeln('// $copySpecPath (TN-12).')
    ..writeln('// Identifiers are the lowerCamelCase of the KN-01 key by `camel()`')
    ..writeln('// of tool/ui_check/src/generator.dart (KN-01 mapping:')
    ..writeln('// docs/design/SPEC_ERRATA.md SE-18).')
    ..writeln()
    ..writeln('/// Texts of the Persian catalog, one member per KN-01 key (CM-10).')
    ..writeln('abstract final class CopyFa {');
  for (int i = 0; i < entries.length; i++) {
    final CopyEntry e = entries[i];
    if (i > 0) {
      b.writeln();
    }
    b.writeln('  /// ${e.id} · `${e.key}`');
    final String lit = _dartLiteral(e.text);
    final List<String> ps = e.params;
    if (ps.isEmpty) {
      b.writeln('  static const String ${e.identifier} = $lit;');
    } else {
      final String args =
          ps.map((String p) => 'required String $p').join(', ');
      b.writeln('  static String ${e.identifier}({$args}) => $lit;');
    }
  }
  b.writeln('}');
  return b.toString();
}

/// Runs every check of the stage. Missing inputs are findings.
CopyResult runCopyStage({
  required List<int>? sourceBytes,
  required String? specText,
  required List<int>? generatedBytes,
}) {
  final List<String> findings = <String>[];
  final List<String> report = <String>[];
  if (sourceBytes == null) {
    findings.add('KN-01 $copySourcePath not found');
  }
  if (specText == null) {
    findings.add('TN-12 $copySpecPath not found');
  }
  final CopySource? source =
      sourceBytes == null ? null : parseCopySource(sourceBytes, findings);
  if (source == null || specText == null) {
    report
      ..addAll(findings.map((String f) => 'FAIL $f'))
      ..add('copy: 0 key(s), ${findings.length} finding(s)');
    return CopyResult(findings, report, 0);
  }

  final Map<String, List<String>> rows = parseSpecRows(specText);
  final Set<String> covered = <String>{};
  findings.addAll(identifierFindings(source.entries));

  for (final CopyEntry e in source.entries) {
    if (!_keyFormat.hasMatch(e.key)) {
      findings.add('KN-01 key `${e.key}` is not `<family>.<NN>[.<suffix>]`');
      continue;
    }
    if (!source.families.contains(e.family)) {
      findings.add('KN-01 key `${e.key}`: family ${e.family} is not in '
          '`meta.families`');
      continue;
    }
    for (final String p in e.params) {
      if (!paramNamesFa.containsKey(p)) {
        findings.add('KN-02 key `${e.key}`: parameter `{$p}` is not a KN-02 '
            'name (${paramNamesFa.keys.join(', ')})');
      }
    }
    findings.addAll(styleFindings(e.key, e.text));
    final List<String>? texts = rows[e.id];
    if (texts == null) {
      findings.add('TN-12 key `${e.key}`: row ${e.id} is not in $copySpecPath');
      continue;
    }
    if (!texts.contains(e.specText)) {
      findings.add('TN-12 key `${e.key}`: «${e.specText}» is not a text of '
          'row ${e.id}');
      continue;
    }
    if (!e.hasSuffix && texts.length > 1) {
      findings.add('KN-01 key `${e.key}`: row ${e.id} has ${texts.length} '
          'texts, so the key needs a semantic suffix');
    }
    covered.add('${e.id}\u0000${e.specText}');
  }

  int rowCount = 0;
  for (final MapEntry<String, List<String>> row in rows.entries) {
    if (!source.families.contains(row.key.split('-').first)) {
      continue;
    }
    rowCount++;
    for (final String t in row.value) {
      if (!covered.contains('${row.key}\u0000$t')) {
        findings.add('MC-21 row ${row.key}: text «$t» has no key in '
            '$copySourcePath');
      }
    }
  }

  final String fresh = generateCopyCatalog(source.entries);
  if (generatedBytes == null) {
    findings.add('MC-21 $copyGeneratedPath is missing (run: dart run '
        'tool/ui_check/ui_check.dart copy-gen)');
  } else {
    final String committed = utf8.decode(generatedBytes, allowMalformed: true);
    if (committed != fresh) {
      final List<String> a = const LineSplitter().convert(committed);
      final List<String> b = const LineSplitter().convert(fresh);
      int line = 0;
      while (line < a.length && line < b.length && a[line] == b[line]) {
        line++;
      }
      findings.add('MC-21 $copyGeneratedPath differs from a fresh generation '
          'at line ${line + 1} (run: dart run tool/ui_check/ui_check.dart '
          'copy-gen)');
    }
  }

  report
    ..add('copy stage (T-050): ${source.entries.length} key(s), '
        'families ${source.families.join(', ')}, $rowCount row(s) of '
        'tables 9-4')
    ..addAll(findings.map((String f) => 'FAIL $f'))
    ..add(findings.isEmpty
        ? 'copy: PASS (KN-01, KN-02, TN-12 الف/ب subset, MC-21 row coverage, '
            'generated file fresh)'
        : 'copy: ${findings.length} finding(s)');
  return CopyResult(findings, report, source.entries.length);
}
