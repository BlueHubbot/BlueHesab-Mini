// T-010 acceptance criterion 3: no raw colour, size or duration literal on
// the page (TK-13, TY-02). Every file of lib/style_guide/ passes the
// `ui_check rules` stage (table 11-2-a) with no finding.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/ui_check/src/rules_stage.dart';

void main() {
  test('lib/style_guide/ has no ui_check rules finding', () {
    final List<File> files = Directory('lib/style_guide')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    for (final File f in files) {
      final String path = f.path.replaceAll(r'\', '/');
      final List<RuleHit> hits = checkFile(path, f.readAsStringSync());
      expect(hits.map((RuleHit h) => '${h.rule} ${h.line}').toList(), isEmpty,
          reason: path);
    }
  });

  test('negative control: a raw colour in the folder is found', () {
    final List<RuleHit> hits = checkFile('lib/style_guide/x.dart',
        'final Object c = Color(0xFF112233);\n');
    expect(hits.map((RuleHit h) => h.rule), contains('MC-01'));
  });

  test('the release entry point does not reach the Style Guide (SG-02)', () {
    final String main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('style_guide'), isFalse);
    expect(main.contains('fixtures'), isFalse);
  });
}
