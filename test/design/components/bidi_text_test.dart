// T-057: BidiText (7-16-7; RT-04, NC-02, NC-03, NC-11 a). Direction
// controls are written as \u escapes: FSI U+2068, LRI U+2066, PDI U+2069,
// RLO U+202E, LRM U+200E.

import 'package:bluehesab_mini/design/components/bidi_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const String fsi = '\u2068';
const String lri = '\u2066';
const String pdi = '\u2069';

void main() {
  group('BidiText.isolate (NC-02, NC-11 a)', () {
    test('auto wraps in FSI … PDI', () {
      expect(BidiText.isolate('abc'), '${fsi}abc$pdi');
    });

    test('ltr wraps in LRI … PDI', () {
      expect(BidiText.isolate('abc', mode: BidiMode.ltr), '${lri}abc$pdi');
    });

    test('empty text stays empty', () {
      expect(BidiText.isolate(''), '');
      expect(BidiText.isolate('', mode: BidiMode.ltr), '');
    });

    test('twice gives the same result as once', () {
      for (final BidiMode m in BidiMode.values) {
        final String once = BidiText.isolate('a${pdi}b', mode: m);
        expect(BidiText.isolate(once, mode: m), once, reason: '$m');
      }
    });

    test('a stray PDI or isolate opener inside the text is removed', () {
      expect(BidiText.isolate('a${pdi}b'), '${fsi}ab$pdi');
      expect(BidiText.isolate('a${lri}b', mode: BidiMode.ltr), '${lri}ab$pdi');
      expect(BidiText.isolate('$fsi$pdi'), '$fsi$pdi',
          reason: 'already a complete (empty) island');
    });

    test('U+202E, LRM and RLM inside the text are kept', () {
      expect(BidiText.isolate('x\u202Ey'), '${fsi}x\u202Ey$pdi');
      expect(BidiText.isolate('\u200E+1', mode: BidiMode.ltr),
          '$lri\u200E+1$pdi');
    });
  });

  group('BidiText widget (NC-03)', () {
    Widget host(Widget child) => Directionality(
          textDirection: TextDirection.rtl,
          child: Center(child: child),
        );

    testWidgets('a Text with the island and TextAlign.start',
        (WidgetTester tester) async {
      await tester.pumpWidget(
          host(const BidiText('a@b.c', mode: BidiMode.ltr)));
      final Text t = tester.widget<Text>(find.byType(Text));
      expect(t.data, '${lri}a@b.c$pdi');
      expect(t.textAlign, TextAlign.start);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the Semantics label has no direction marks',
        (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      await tester.pumpWidget(host(const BidiText('\u200E+12')));
      expect(find.bySemanticsLabel('+12'), findsOneWidget);
      expect(BidiText.plain('$lri\u200Ex\u202Ey$pdi'), 'xy');
      h.dispose();
    });
  });
}
