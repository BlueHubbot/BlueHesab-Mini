// Tokens 2.0 hold the approved theme values (T-012 criterion 1; ADR-UI-011;
// ADVISOR_REPLY-002 Action 5; owner approval 2026-11-16 in
// docs/architecture/DECISIONS.md).
//
// Every colour of design/tokens/design_tokens.json equals, per theme, the
// derived role of design/brand/themes-v3-candidate.json (whose 28 owner
// values the owner approved as proposed) or, for the two on-background
// roles, the on_bg_text / on_bg_text2 value of design/brand/themes-v2.json.
// The eight one-to-one roles are also compared with themes-v2 directly.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/ui_check/src/contrast.dart';
import '../../tool/ui_check/src/token_registry.dart';

Map<String, Object?> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

Map<String, Object?> _obj(Object? v) => v! as Map<String, Object?>;

void main() {
  final Map<String, Object?> tokens = _read('design/tokens/design_tokens.json');
  final Map<String, Object?> color = _obj(tokens['color']);
  final Map<String, Object?> candidate =
      _obj(_read('design/brand/themes-v3-candidate.json')['themes']);
  final Map<String, Object?> v2 =
      _obj(_read('design/brand/themes-v2.json')['themes']);

  test('tokens 2.0: four themes in ADR-UI-011 order', () {
    expect(_obj(tokens['meta'])['tokens-version'], '2.0');
    expect(_obj(tokens['meta'])['format-version'], 2);
    expect(color.keys.toList(), themeNames);
    expect(v2.keys.toList(), themeNames);
  });

  for (final String t in themeNames) {
    test('theme $t: every colour equals the approved table', () {
      final Map<String, Object?> c = _obj(color[t]);
      final Map<String, Object?> derived = _obj(_obj(candidate[t])['derived']);
      final Map<String, Object?> src = _obj(v2[t]);
      final Map<String, Object?> roles = _obj(src['roles']);
      expect(c.keys.toList(), colorNames());
      for (final String n in colorNames()) {
        final Object? want = switch (n) {
          'on-background-text' => src['on_bg_text'],
          'on-background-text-secondary' => src['on_bg_text2'],
          _ => derived[n],
        };
        expect(c[n], want, reason: '$t $n');
      }
      // One-to-one roles straight from themes-v2 (derivation rule).
      const Map<String, String> direct = <String, String>{
        'background': 'bg',
        'surface': 'surface',
        'surface-raised': 'surface2',
        'border': 'line',
        'ring-track': 'line',
        'text-primary': 'ink',
        'text-secondary': 'text2',
        'on-fill': 'onaccent',
        'primary': 'accent',
      };
      direct.forEach((String token, String role) {
        expect(c[token], roles[role], reason: '$t $token');
      });
    });

    test('theme $t: shadows follow the theme mode', () {
      final Map<String, Object?> c = _obj(color[t]);
      final bool dark =
          relativeLuminance(c['surface']! as String) < darkSurfaceLuminance;
      expect(dark, _obj(candidate[t])['mode'] == 'dark');
      for (final String level in <String>['elev-1', 'elev-2']) {
        final Map<String, Object?> s =
            _obj(_obj(_obj(tokens['elevation'])[level])[t]);
        expect(s['color'], dark ? '#000000' : c['text-primary'],
            reason: '$t $level');
      }
    });
  }
}
