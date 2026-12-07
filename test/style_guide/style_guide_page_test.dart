// T-010 widget tests of the Style Guide page: swatches per theme
// (criterion 1), one test per control (criterion 2), the amount (criterion
// 4). SG-03, SG-05, SG-06, DS-01, NM-01, MN-03, HI-09.

import 'dart:convert';
import 'dart:io';

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/style_guide/src/sg_text.dart';
import 'package:bluehesab_mini/style_guide/style_guide_main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder _key(String k) => find.byKey(ValueKey<String>(k));

String _amountText(WidgetTester tester) =>
    tester.widget<Text>(_key('sg.amount.number')).data!;

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.tap(_key(key));
  await tester.pump();
}

void main() {
  final Map<String, Object?> color = (jsonDecode(
          File('design/tokens/design_tokens.json').readAsStringSync())
      as Map<String, Object?>)['color']! as Map<String, Object?>;

  testWidgets('DS-01 defaults: Ivory, RTL, Persian digits, scale 1.0',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    expect(find.text(sgxTitle), findsWidgets);
    expect(find.text(sgxTokens), findsOneWidget);
    final BuildContext title = tester.element(_key('sg.title'));
    expect(Directionality.of(title), TextDirection.rtl);
    expect(MediaQuery.textScalerOf(title).scale(10), 10);
    expect(tester.widget<ColoredBox>(_key('sg.page')).color,
        DesignTokens.colorsIvory.background);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every colour token of every theme has a swatch',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    for (final String theme in DesignTokens.themeIds) {
      await _tap(tester, 'sg.control.theme.$theme');
      final List<String> names =
          (color[theme]! as Map<String, Object?>).keys.toList();
      final Finder swatches = find.byWidgetPredicate((Widget w) {
        final Key? k = w.key;
        return k is ValueKey<String> && k.value.startsWith('sg.color.');
      });
      expect(swatches, findsNWidgets(names.length), reason: theme);
      for (final String n in names) {
        expect(_key('sg.color.$n'), findsOneWidget, reason: '$theme $n');
      }
      expect(find.textContaining(' FAIL'), findsNothing, reason: theme);
    }
  });

  testWidgets('theme control switches the whole page',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    for (final String theme in DesignTokens.themeIds) {
      await _tap(tester, 'sg.control.theme.$theme');
      expect(tester.widget<ColoredBox>(_key('sg.page')).color,
          DesignTokens.colorsByTheme[theme]!.background,
          reason: theme);
    }
  });

  testWidgets('direction control flips the page (SGX-03)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.rtl');
    expect(Directionality.of(tester.element(_key('sg.title'))),
        TextDirection.ltr);
    await _tap(tester, 'sg.control.rtl');
    expect(Directionality.of(tester.element(_key('sg.title'))),
        TextDirection.rtl);
  });

  testWidgets('Latin digits control changes only the digits (SGX-05, DS-05)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    expect(_amountText(tester),
        '۴۰٬۲۵۰٬۰۰۰');
    await _tap(tester, 'sg.control.latin');
    expect(_amountText(tester), '40,250,000');
  });

  testWidgets('worst-case control shows W-01 in full (SGX-06)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.latin');
    await _tap(tester, 'sg.control.worst');
    expect(_amountText(tester), '987,654,321,012,345');
  });

  testWidgets('text scale control sets 1.0 / 1.5 / 2.0 (SGX-04)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    for (final int s in <int>[150, 200, 100]) {
      await _tap(tester, 'sg.control.scale.$s');
      expect(
          MediaQuery.textScalerOf(tester.element(_key('sg.title'))).scale(100),
          s);
    }
  });

  testWidgets('amount: number island then the toman unit (MN-03)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    expect(_key('sg.amount.unit'), findsOneWidget);
    // T-061: the components section draws toman units too; look only in the
    // token section's amount.
    expect(
        find.descendant(
            of: _key('sg.amount'), matching: find.text(sgUnitToman)),
        findsOneWidget);
    expect(
        Directionality.of(tester.element(_key('sg.amount.number'))),
        TextDirection.ltr);
  });

  testWidgets('Compact 360x640 at text scale 2.0, every theme: no exception',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.scale.200');
    await _tap(tester, 'sg.control.worst');
    for (final String theme in DesignTokens.themeIds) {
      await _tap(tester, 'sg.control.theme.$theme');
      expect(tester.takeException(), isNull, reason: theme);
    }
  });
}
