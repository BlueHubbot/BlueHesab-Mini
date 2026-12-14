// T-076: PageHeader v0, title and subtitle (7-15; PH-09 items a, b without
// back/actions, c, f first half, g title header, h; tables 7-15-a and
// 7-15-b; PH-06 colours under the SE-13 interim rule). Texts are Latin so
// widths do not depend on how the test font draws Persian (MC-17 applies to
// lib/ only). Goldens are not part of this slice (T-076 non-goals).

import 'package:bluehesab_mini/design/components/page_header.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const String title = 'Today';
const String subtitle = 'Saturday 2 Aban';

Widget host(
  PageHeaderVM vm, {
  double width = 360,
  double scale = 1.0,
  String theme = 'ivory',
  TextDirection dir = TextDirection.rtl,
  double insetTop = 0,
}) =>
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(scale),
        viewPadding: EdgeInsets.only(top: insetTop),
        padding: EdgeInsets.only(top: insetTop),
      ),
      child: Theme(
        data: ThemeData(extensions: <ThemeExtension<dynamic>>[
          AppColors(DesignTokens.colorsByTheme[theme]!),
        ]),
        child: Directionality(
          textDirection: dir,
          // The test view is 800 wide: let the header be [width] wide
          // anyway, with unbounded height so the bar sizes itself.
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: width,
            maxWidth: width,
            minHeight: 0,
            maxHeight: double.infinity,
            child: PageHeader(vm: vm),
          ),
        ),
      ),
    );

double barHeight(WidgetTester tester) =>
    tester.getSize(find.byKey(PageHeader.barKey)).height;

RenderParagraph paragraph(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text));

void main() {
  group('table 7-15-b heights (PH-09 a)', () {
    final Map<double, double> barNoSubtitle = <double, double>{
      1.0: 64,
      1.5: 64,
      2.0: 68,
    };
    final Map<double, double> barWithSubtitle = <double, double>{
      1.0: 64,
      1.5: 87,
      2.0: 116,
    };
    final Map<double, double> rowSubtitleOnly = <double, double>{
      1.0: 24,
      1.5: 36,
      2.0: 48,
    };

    for (final double s in barNoSubtitle.keys) {
      testWidgets('Compact bar without subtitle at scale $s', (tester) async {
        await tester.pumpWidget(
            host(const PageHeaderVM(title: title), scale: s));
        expect(barHeight(tester), barNoSubtitle[s]);
      });
      testWidgets('Compact bar with subtitle at scale $s', (tester) async {
        await tester.pumpWidget(host(
            const PageHeaderVM(title: title, subtitle: subtitle),
            scale: s));
        expect(barHeight(tester), barWithSubtitle[s]);
      });
      testWidgets('Medium bar with subtitle at scale $s', (tester) async {
        await tester.pumpWidget(host(
            const PageHeaderVM(title: title, subtitle: subtitle),
            width: 768,
            scale: s));
        expect(barHeight(tester), barWithSubtitle[s]);
      });
      for (final double w in <double>[1024, 1280]) {
        testWidgets('row (width $w) with subtitle only at scale $s',
            (tester) async {
          await tester.pumpWidget(host(
              const PageHeaderVM(title: title, subtitle: subtitle),
              width: w,
              scale: s));
          expect(tester.getSize(find.byKey(PageHeader.rowKey)).height,
              rowSubtitleOnly[s]);
          // Space-4 above the row, from TopBar (table 7-15-a).
          expect(tester.getTopLeft(find.byKey(PageHeader.rowKey)).dy,
              DesignTokens.space4);
        });
      }
    }

    testWidgets('the bar sits under the top inset (table 7-15-a)',
        (tester) async {
      await tester.pumpWidget(
          host(const PageHeaderVM(title: title), insetTop: 24));
      expect(tester.getTopLeft(find.byKey(PageHeader.barKey)).dy, 24);
      expect(barHeight(tester), 64);
    });
  });

  group('table 7-15-a geometry (PH-09 b, no back, no actions)', () {
    for (final TextDirection dir in TextDirection.values) {
      testWidgets('Compact 360, $dir: text from 16 to 344', (tester) async {
        await tester.pumpWidget(host(
            const PageHeaderVM(title: title, subtitle: subtitle),
            dir: dir));
        final Rect t = tester.getRect(find.text(title));
        final Rect s = tester.getRect(find.text(subtitle));
        expect(t.left, 16);
        expect(t.right, 344);
        expect(s.left, t.left);
        expect(s.right, t.right);
        expect(s.top, t.bottom); // directly under the title
        expect(paragraph(tester, title).textDirection, dir);
      });
      testWidgets('Medium 768, $dir: text from 24 to 744', (tester) async {
        await tester.pumpWidget(host(
            const PageHeaderVM(title: title, subtitle: subtitle),
            width: 768,
            dir: dir));
        final Rect t = tester.getRect(find.text(title));
        expect(t.left, 24);
        expect(t.right, 744);
        expect(tester.getRect(find.text(subtitle)).left, 24);
      });
      testWidgets('Expanded 1024, $dir: subtitle row from 32 to 992',
          (tester) async {
        await tester.pumpWidget(host(
            const PageHeaderVM(title: title, subtitle: subtitle),
            width: 1024,
            dir: dir));
        final Rect s = tester.getRect(find.text(subtitle));
        expect(s.left, 32);
        expect(s.right, 992);
      });
    }

    testWidgets('the title is aligned at start, in the inherited direction',
        (tester) async {
      await tester.pumpWidget(host(const PageHeaderVM(title: title)));
      final RenderParagraph p = paragraph(tester, title);
      expect(p.textAlign, TextAlign.start);
      expect(p.textDirection, TextDirection.rtl);
    });
  });

  group('long title (PH-09 c)', () {
    // 15 words of 5 letters and 14 spaces (89) plus one letter: 90.
    final String long = '${List<String>.filled(15, 'Title').join(' ')}x';
    for (final double s in <double>[1.0, 2.0]) {
      testWidgets('90 characters at 360, scale $s: one line with an ellipsis',
          (tester) async {
        expect(long.length, 90);
        final SemanticsHandle handle = tester.ensureSemantics();
        await tester.pumpWidget(host(PageHeaderVM(title: long), scale: s));
        final RenderParagraph p = paragraph(tester, long);
        expect(p.maxLines, 1);
        expect(p.overflow, TextOverflow.ellipsis);
        expect(p.didExceedMaxLines, isTrue);
        expect(p.size.height, DesignTokens.textTitle.line * s);
        expect(find.bySemanticsLabel(long), findsOneWidget);
        handle.dispose();
      });
    }
  });

  group('Expanded and Large (PH-09 f, PG-02)', () {
    for (final double w in <double>[1024, 1280]) {
      testWidgets('width $w without subtitle: nothing is built',
          (tester) async {
        await tester.pumpWidget(
            host(const PageHeaderVM(title: title), width: w));
        expect(find.text(title), findsNothing);
        expect(find.byKey(PageHeader.barKey), findsNothing);
        expect(find.byKey(PageHeader.rowKey), findsNothing);
        expect(tester.getSize(find.byType(PageHeader)).height, 0);
      });
      testWidgets('width $w with subtitle: only the subtitle (TopBar draws '
          'the title)', (tester) async {
        await tester.pumpWidget(host(
            const PageHeaderVM(title: title, subtitle: subtitle),
            width: w));
        expect(find.text(title), findsNothing);
        expect(find.text(subtitle), findsOneWidget);
        expect(find.byKey(PageHeader.barKey), findsNothing);
      });
    }
  });

  testWidgets('Semantics: title header node, subtitle its own node after it '
      '(PH-07, PH-09 g)', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
        host(const PageHeaderVM(title: title, subtitle: subtitle)));
    final SemanticsNode t = tester.getSemantics(find.bySemanticsLabel(title));
    final SemanticsNode s =
        tester.getSemantics(find.bySemanticsLabel(subtitle));
    expect(t.label, title);
    expect(s.label, subtitle);
    SemanticsProperties nearest(String text) => tester
        .widget<Semantics>(find
            .ancestor(of: find.text(text), matching: find.byType(Semantics))
            .first)
        .properties;
    expect(nearest(title).header, isTrue);
    expect(nearest(subtitle).header, isNot(isTrue));
    expect(s.id, isNot(t.id));
    expect(
        tester.getRect(find.text(subtitle)).top >=
            tester.getRect(find.text(title)).bottom,
        isTrue);
    handle.dispose();
  });

  for (final String theme in <String>['ivory', 'plum', 'clay', 'glow']) {
    testWidgets('colours in $theme (PH-06 under SE-13, TK-10, TK-11)',
        (tester) async {
      await tester.pumpWidget(host(
          const PageHeaderVM(title: title, subtitle: subtitle),
          theme: theme));
      final TokenColors c = DesignTokens.colorsByTheme[theme]!;
      expect(paragraph(tester, title).text.style?.color, c.onBackgroundText);
      expect(
          paragraph(tester, subtitle).text.style?.color, c.onBackgroundText);
      final Iterable<ColoredBox> boxes = tester.widgetList<ColoredBox>(
          find.descendant(
              of: find.byType(PageHeader), matching: find.byType(ColoredBox)));
      expect(boxes.map((ColoredBox b) => b.color).toList(),
          <Color>[c.background]);
      // No border, shadow or elevation anywhere in the header.
      for (final Type t in <Type>[
        DecoratedBox,
        PhysicalModel,
        PhysicalShape,
        Material,
      ]) {
        expect(
            find.descendant(
                of: find.byType(PageHeader), matching: find.byType(t)),
            findsNothing,
            reason: '$t');
      }
    });
  }

  testWidgets('no motion: nothing animates after the first frame (PH-09 h)',
      (tester) async {
    await tester.pumpWidget(
        host(const PageHeaderVM(title: title, subtitle: subtitle)));
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
