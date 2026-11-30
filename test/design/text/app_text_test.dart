// Type-role text styles (T-051; TY-02, MC-07, NM-04; ESC-010 →
// ADVISOR_REPLY-010 Decision A).

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../tool/ui_check/src/rules_stage.dart';

/// Token name of table 3-1 → (role, accessor through `context.text`).
Map<String, (TokenTextRole, TextStyle Function(AppText))> _roles() =>
    <String, (TokenTextRole, TextStyle Function(AppText))>{
      'caption': (DesignTokens.textCaption, (AppText t) => t.caption),
      'body-sm': (DesignTokens.textBodySm, (AppText t) => t.bodySm),
      'body': (DesignTokens.textBody, (AppText t) => t.body),
      'label': (DesignTokens.textLabel, (AppText t) => t.label),
      'title-sm': (DesignTokens.textTitleSm, (AppText t) => t.titleSm),
      'title': (DesignTokens.textTitle, (AppText t) => t.title),
      'heading': (DesignTokens.textHeading, (AppText t) => t.heading),
      'display': (DesignTokens.textDisplay, (AppText t) => t.display),
    };

void main() {
  test('every role of the token file has a context.text getter', () {
    final Map<String, Object?> json = jsonDecode(
            File('design/tokens/design_tokens.json').readAsStringSync())
        as Map<String, Object?>;
    final Map<String, Object?> typography =
        json['typography']! as Map<String, Object?>;
    final Map<String, Object?> scale =
        typography['scale']! as Map<String, Object?>;
    expect(_roles().keys.toSet(), scale.keys.toSet());
  });

  test('generated style = size, weight, line/size, letter spacing; no colour, '
      'no family', () {
    _roles().forEach(
        (String name, (TokenTextRole, TextStyle Function(AppText)) e) {
      final TokenTextRole r = e.$1;
      final TextStyle s = r.style;
      expect(s.fontSize, r.size, reason: name);
      expect(s.fontWeight, r.weight, reason: name);
      expect(s.height, r.line / r.size, reason: name);
      expect(s.letterSpacing, DesignTokens.letterSpacing, reason: name);
      expect(s.color, isNull, reason: name);
      expect(s.fontFamily, isNull, reason: name);
      expect(s.fontFeatures, isNull, reason: name);
    });
  });

  test('tabular style adds only tabular figures (NM-04)', () {
    final TokenTextRole r = DesignTokens.textBody;
    expect(r.tabularStyle.fontFeatures,
        const <FontFeature>[FontFeature.tabularFigures()]);
    expect(r.tabularStyle.copyWith(fontFeatures: <FontFeature>[]).fontSize,
        r.style.fontSize);
  });

  testWidgets('context.text.<token> and context.text.tabular.<token>',
      (WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(Builder(builder: (BuildContext c) {
      ctx = c;
      return const SizedBox.shrink();
    }));
    _roles().forEach(
        (String name, (TokenTextRole, TextStyle Function(AppText)) e) {
      expect(e.$2(ctx.text), e.$1.style, reason: name);
      expect(e.$2(ctx.text.tabular), e.$1.tabularStyle, reason: name);
    });
  });

  test('MC-07: a sized TextStyle is allowed only in the generated file', () {
    const String src =
        'TextStyle a() => TextStyle(fontSize: size, height: line / size);\n';
    expect(checkFile('lib/design/tokens/design_tokens.g.dart', src), isEmpty);
    expect(checkFile('lib/design/text/app_text.dart', src).single.rule,
        'MC-07');
  });

  test('MC-07: the real context.text file and the generated file are clean',
      () {
    for (final String path in <String>[
      'lib/design/text/app_text.dart',
      'lib/design/tokens/design_tokens.g.dart',
      'lib/style_guide/src/sg_type.dart',
    ]) {
      expect(checkFile(path, File(path).readAsStringSync()), isEmpty,
          reason: path);
    }
  });
}
