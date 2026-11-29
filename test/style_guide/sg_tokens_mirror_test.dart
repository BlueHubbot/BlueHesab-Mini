// T-010: the Style Guide tables equal design/tokens/design_tokens.json
// (SG-05, VT-02, AX-06; acceptance criterion 1).

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/style_guide/src/sg_color_table.dart';
import 'package:bluehesab_mini/style_guide/src/sg_contrast.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _tokens() =>
    jsonDecode(File('design/tokens/design_tokens.json').readAsStringSync())
        as Map<String, Object?>;

void main() {
  final Map<String, Object?> tokens = _tokens();
  final Map<String, Object?> color = tokens['color']! as Map<String, Object?>;

  test('themes are the four of the token file, in order', () {
    expect(DesignTokens.themeIds, color.keys.toList());
  });

  for (final String theme in DesignTokens.themeIds) {
    test('$theme: swatch table = color.$theme (names, order, hex)', () {
      final Map<String, Object?> file =
          color[theme]! as Map<String, Object?>;
      final Map<String, ui.Color> table =
          sgColorTable(DesignTokens.colorsByTheme[theme]!);
      expect(table.keys.toList(), file.keys.toList());
      for (final MapEntry<String, ui.Color> e in table.entries) {
        expect(sgHex(e.value), (file[e.key]! as String).toUpperCase(),
            reason: '$theme ${e.key}');
      }
    });
  }

  test('text surfaces = contrast.surfaces', () {
    final Map<String, Object?> contrast =
        tokens['contrast']! as Map<String, Object?>;
    final Map<String, Object?> surfaces =
        contrast['surfaces']! as Map<String, Object?>;
    expect(sgTextSurfaces.keys.toList(), surfaces.keys.toList());
    surfaces.forEach((String t, Object? v) {
      expect(sgTextSurfaces[t], (v! as List<Object?>).cast<String>(),
          reason: t);
    });
  });

  test('contrast sets = contrast.groups; counts and minima per theme', () {
    final Map<String, Object?> contrast =
        tokens['contrast']! as Map<String, Object?>;
    final List<(String, double, Map<String, Object?>)> fileSets =
        <(String, double, Map<String, Object?>)>[];
    for (final Object? g in contrast['groups']! as List<Object?>) {
      final Map<String, Object?> group = g! as Map<String, Object?>;
      for (final Object? s in group['sets']! as List<Object?>) {
        final Map<String, Object?> set = s! as Map<String, Object?>;
        final num th = (set['threshold'] ?? group['threshold'])! as num;
        fileSets.add((group['id']! as String, th.toDouble(), set));
      }
    }
    expect(sgContrastSets.length, fileSets.length);
    int checked = 0;
    for (int i = 0; i < fileSets.length; i++) {
      final (String id, double th, Map<String, Object?> f) = fileSets[i];
      final SgContrastSet s = sgContrastSets[i];
      final String where = 'set ${i + 1} ($id)';
      expect(s.group, id, reason: where);
      expect(s.threshold, th, reason: where);
      expect(s.zip, f['mode'] == 'zip', reason: where);
      expect(s.fg, (f['fg']! as List<Object?>).cast<String>(), reason: where);
      final Object? bg = f['bg'];
      if (bg == 'text-surfaces') {
        expect(s.bg, isNull, reason: where);
      } else {
        expect(s.bg, (bg! as List<Object?>).cast<String>(), reason: where);
      }
      final Map<String, Object?> count = f['count']! as Map<String, Object?>;
      final Map<String, Object?> min = f['min']! as Map<String, Object?>;
      for (final String t in DesignTokens.themeIds) {
        final SgContrastResult r = sgEvaluate(s, t);
        expect(r.pairs, count[t], reason: '$where $t count');
        expect(sgRatioText(r.min), (min[t]! as num).toStringAsFixed(2),
            reason: '$where $t min');
        expect(r.failing, 0, reason: '$where $t');
        checked += r.pairs;
      }
    }
    // AX-06: 408 VTG-01…09 checks plus 12 VTG-10 checks.
    expect(checked, 420);
  });
}
