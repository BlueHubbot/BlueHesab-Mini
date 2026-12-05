// T-057: CurrencyAmount, exact form (7-4; CA-01…CA-05, the CA-02 test of
// CA-08; MN-03, RT-07, VI-17, VI-20, NM-04). Amounts come from the real
// MoneyFormatter (T-056) or, for the fit tests, from a MoneyVM with Latin
// digits and a Latin unit, so text widths do not depend on how the test font
// draws Persian glyphs.

import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/design/components/bidi_text.dart';
import 'package:bluehesab_mini/design/components/currency_amount.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/format/fa_words.dart';

final MoneyFormatter toman = MoneyFormatter(
    unit: RialDisplayUnit.toman, digits: DigitSet.persian, words: faWords());

/// [t] toman as rials.
Money tomans(int t) => Money.rial(BigInt.from(t) * BigInt.from(10));

Widget host(
  Widget child, {
  TextDirection dir = TextDirection.rtl,
  String theme = 'ivory',
  double scale = 1,
  double? width,
}) =>
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Theme(
        data: ThemeData(extensions: <ThemeExtension<dynamic>>[
          AppColors(DesignTokens.colorsByTheme[theme]!),
        ]),
        child: Directionality(
          textDirection: dir,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

/// The style the number is painted with.
TextStyle numberStyle(WidgetTester tester) => tester
    .widget<RichText>(find.descendant(
        of: find.byType(BidiText), matching: find.byType(RichText)))
    .text
    .style!;

/// The style the unit is painted with.
TextStyle unitStyle(WidgetTester tester, String unit) => tester
    .widget<RichText>(find.descendant(
        of: find.widgetWithText(Text, unit), matching: find.byType(RichText)))
    .text
    .style!;

void main() {
  group('structure (MN-03, RT-07, CA-03, VI-17, NM-04)', () {
    testWidgets('number island, space-1, unit in logical order',
        (WidgetTester tester) async {
      final MoneyVM vm = toman(tomans(125000));
      await tester.pumpWidget(
          host(CurrencyAmount(money: vm, role: DesignTokens.textTitle.style)));
      final Row row = tester.widget<Row>(find.byType(Row));
      expect(row.children, hasLength(3));
      expect(find.descendant(of: find.byWidget(row.children[0]),
          matching: find.byType(BidiText)), findsOneWidget);
      final BidiText number = tester.widget<BidiText>(find.byType(BidiText));
      expect(number.text, vm.numberText);
      expect(number.mode, BidiMode.ltr);
      expect((row.children[1] as SizedBox).width, DesignTokens.space1);
      expect(row.crossAxisAlignment, CrossAxisAlignment.baseline);
      expect(row.textBaseline, TextBaseline.alphabetic);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the unit is left of the number in RTL, right of it in LTR',
        (WidgetTester tester) async {
      final MoneyVM vm = toman(tomans(125000));
      for (final TextDirection dir in TextDirection.values) {
        await tester.pumpWidget(host(
            CurrencyAmount(money: vm, role: DesignTokens.textTitle.style),
            dir: dir));
        final double numberX = tester.getCenter(find.byType(BidiText)).dx;
        final double unitX =
            tester.getCenter(find.widgetWithText(Text, vm.unitText)).dx;
        if (dir == TextDirection.rtl) {
          expect(unitX, lessThan(numberX), reason: 'RTL');
        } else {
          expect(unitX, greaterThan(numberX), reason: 'LTR');
        }
      }
    });

    testWidgets('tabular number in the parent role; unit caption',
        (WidgetTester tester) async {
      final MoneyVM vm = toman(tomans(125000));
      await tester.pumpWidget(host(
          CurrencyAmount(money: vm, role: DesignTokens.textHeading.style)));
      final TextStyle n = numberStyle(tester);
      expect(n.fontSize, DesignTokens.textHeading.size);
      expect(n.fontWeight, DesignTokens.textHeading.weight);
      expect(n.fontFeatures, DesignTokens.textHeading.tabularStyle.fontFeatures);
      final TextStyle u = unitStyle(tester, vm.unitText);
      expect(u.fontSize, DesignTokens.textCaption.size);
    });
  });

  group('colour and sign (CA-04, VI-20, TK-03)', () {
    testWidgets('tone colours and the unit colour in every theme',
        (WidgetTester tester) async {
      for (final String theme in DesignTokens.themeIds) {
        final TokenColors c = DesignTokens.colorsByTheme[theme]!;
        final Map<MoneyVM, Color> cases = <MoneyVM, Color>{
          toman(tomans(125000)): c.textPrimary,
          toman(tomans(-125000)): c.textPrimary,
          toman(tomans(125000), tone: AmountTone.positive): c.success,
          toman(tomans(-125000),
              tone: AmountTone.critical, statusText: 'S'): c.danger,
        };
        for (final MapEntry<MoneyVM, Color> e in cases.entries) {
          await tester.pumpWidget(host(
              CurrencyAmount(money: e.key, role: DesignTokens.textTitle.style),
              theme: theme));
          expect(numberStyle(tester).color, e.value,
              reason: '$theme ${e.key.tone} ${e.key.numberText}');
          expect(unitStyle(tester, e.key.unitText).color, c.textSecondary,
              reason: theme);
        }
      }
    });

    testWidgets('the number text is drawn as given (CA-01)',
        (WidgetTester tester) async {
      final MoneyVM vm = toman(tomans(125000), tone: AmountTone.positive);
      await tester.pumpWidget(
          host(CurrencyAmount(money: vm, role: DesignTokens.textTitle.style)));
      expect(tester.widget<BidiText>(find.byType(BidiText)).text,
          vm.numberText);
    });
  });

  group('Semantics (CA-05)', () {
    testWidgets('one node labelled spokenText; the parts are excluded',
        (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      final MoneyVM vm = toman(tomans(-125000));
      await tester.pumpWidget(
          host(CurrencyAmount(money: vm, role: DesignTokens.textTitle.style)));
      expect(find.bySemanticsLabel(vm.spokenText), findsOneWidget);
      expect(find.bySemanticsLabel(vm.unitText), findsNothing);
      expect(find.bySemanticsLabel(BidiText.plain(vm.numberText)),
          findsNothing);
      h.dispose();
    });
  });

  group('fit ladder (CA-02)', () {
    const List<double> widths = <double>[300, 220, 160, 130, 100, 90];

    test('number and unit fit on one line', () {
      expect(
          resolveAmountFit(
              numberWidths: widths, unitWidth: 40, gap: 4, maxWidth: 344),
          (step: 0, unitBelow: false, scroll: false));
    });

    test('an unbounded width never steps', () {
      expect(
          resolveAmountFit(
              numberWidths: widths,
              unitWidth: 40,
              gap: 4,
              maxWidth: double.infinity),
          (step: 0, unitBelow: false, scroll: false));
    });

    test('first the unit moves to the second line', () {
      expect(
          resolveAmountFit(
              numberWidths: widths, unitWidth: 40, gap: 4, maxWidth: 343),
          (step: 0, unitBelow: true, scroll: false));
      expect(
          resolveAmountFit(
              numberWidths: widths, unitWidth: 40, gap: 4, maxWidth: 300),
          (step: 0, unitBelow: true, scroll: false));
    });

    test('then the role steps down until the number fits', () {
      expect(
          resolveAmountFit(
              numberWidths: widths, unitWidth: 40, gap: 4, maxWidth: 299),
          (step: 1, unitBelow: true, scroll: false));
      expect(
          resolveAmountFit(
              numberWidths: widths, unitWidth: 40, gap: 4, maxWidth: 150),
          (step: 3, unitBelow: true, scroll: false));
      expect(
          resolveAmountFit(
              numberWidths: widths, unitWidth: 40, gap: 4, maxWidth: 90),
          (step: 5, unitBelow: true, scroll: false));
    });

    test('only past the last role does the number scroll', () {
      expect(
          resolveAmountFit(
              numberWidths: widths, unitWidth: 40, gap: 4, maxWidth: 89),
          (step: 5, unitBelow: true, scroll: true));
    });

    testWidgets('the ladder starts at the parent role and ends at body-sm',
        (WidgetTester tester) async {
      // 7 Latin glyphs: at most 308 px in display (44), at least 192 px in
      // heading (32: six digits) and at most 168 px in title (24).
      final MoneyVM vm = MoneyVM(
          numberText: '125,000', unitText: 'ABCDEFGH', spokenText: 's');
      await tester.pumpWidget(host(
          CurrencyAmount(money: vm, role: DesignTokens.textDisplay.style),
          width: 340));
      expect(find.byType(Row), findsNothing, reason: 'unit below');
      expect(numberStyle(tester).fontSize, DesignTokens.textDisplay.size);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(host(
          CurrencyAmount(money: vm, role: DesignTokens.textDisplay.style),
          width: 180));
      expect(numberStyle(tester).fontSize, DesignTokens.textTitle.size);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'CA-08: 15 digits at width 144 and scale 2.0: unit below, role down, '
        'no overflow', (WidgetTester tester) async {
      final MoneyVM vm = MoneyVM(
          numberText: '123,456,789,012,345', unitText: 'IRR', spokenText: 's');
      await tester.pumpWidget(host(
          CurrencyAmount(money: vm, role: DesignTokens.textDisplay.style),
          scale: 2,
          width: 144));
      expect(tester.takeException(), isNull);
      expect(find.byType(Row), findsNothing);
      final Rect number = tester.getRect(find.byType(BidiText));
      final Rect unit = tester.getRect(find.widgetWithText(Text, 'IRR'));
      expect(unit.top, greaterThanOrEqualTo(number.bottom - 0.01),
          reason: 'the unit is on the second line');
      expect(numberStyle(tester).fontSize,
          lessThan(DesignTokens.textDisplay.size));
      expect(numberStyle(tester).fontSize, DesignTokens.textBodySm.size,
          reason: 'too wide for every role: the last step, scrolling');
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(
          tester.getRect(find.byType(CurrencyAmount)).width,
          lessThanOrEqualTo(144));
    });
  });

  group('context.colors (TK-03)', () {
    testWidgets('returns the theme tokens', (WidgetTester tester) async {
      late TokenColors read;
      await tester.pumpWidget(host(Builder(builder: (BuildContext context) {
        read = context.colors;
        return const SizedBox.shrink();
      }), theme: 'plum'));
      expect(identical(read, DesignTokens.colorsPlum), isTrue);
    });

    testWidgets('fails loudly without AppColors', (WidgetTester tester) async {
      Object? error;
      await tester.pumpWidget(Builder(builder: (BuildContext context) {
        try {
          context.colors;
        } on FlutterError catch (e) {
          error = e;
        }
        return const SizedBox.shrink();
      }));
      expect(error, isA<FlutterError>());
    });

    test('themes swap at the midpoint, never blend', () {
      const AppColors a = AppColors(DesignTokens.colorsIvory);
      const AppColors b = AppColors(DesignTokens.colorsGlow);
      expect(a.lerp(b, 0.49), same(a));
      expect(a.lerp(b, 0.5), same(b));
      expect(a.lerp(null, 1), same(a));
      expect(a.copyWith().tokens, same(DesignTokens.colorsIvory));
    });
  });
}
