// T-059: SummaryCard ready state (7-5; SC-01…SC-07, SC-09; SC-10 items 1,
// 2, 3, 5, 6; ADVISOR_REPLY-013 Action 4, second half). Amounts are Latin
// MoneyVMs so text widths and heights do not depend on how the test font
// draws Persian glyphs (hero numbers are short enough that number, space-1
// and unit fit 328px in `display`, so CA-02 keeps one line); texts are Latin (MC-17 applies to lib/, and the
// catalog has no rows for these fixtures).

import 'package:bluehesab_mini/app/label_joins_fa.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/design/components/currency_amount.dart';
import 'package:bluehesab_mini/design/components/label_joins.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Latin test joins with separators that differ from the catalog's, so each
// expectation shows which of FMX-10 / FMX-11 built which part (T-060).
String _list({required String previous, required String next}) =>
    '$previous | $next';
String _labelled({required String title, required String value}) =>
    '$title = $value';
const LabelJoins joins = LabelJoins(list: _list, labelled: _labelled);

MoneyVM latin(String number, {String unit = 'IRR', String spoken = 'amount'}) =>
    MoneyVM(numberText: number, unitText: unit, spokenText: spoken);

HeroValue moneyHero(String number, {String spoken = 'amount'}) =>
    HeroValue.money(
      minor: BigInt.from(1250000),
      format: (BigInt _) => latin(number, spoken: spoken),
    );

SummaryRowVM row(String? label, String number, {String spoken = 'row'}) =>
    SummaryRowVM.money(label: label, money: latin(number, spoken: spoken));

Widget host(
  Widget child, {
  String theme = 'ivory',
  double cardWidth = 360,
  double windowWidth = 360,
  TextDirection dir = TextDirection.rtl,
}) =>
    MediaQuery(
      data: MediaQueryData(size: Size(windowWidth, 800)),
      child: Theme(
        data: ThemeData(extensions: <ThemeExtension<dynamic>>[
          AppColors(DesignTokens.colorsByTheme[theme]!),
        ]),
        child: Directionality(
          textDirection: dir,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(width: cardWidth, child: child),
          ),
        ),
      ),
    );

/// The card's own Semantics widget (SC-09): the container under SummaryCard.
Finder cardSemantics() => find
    .descendant(
      of: find.byType(SummaryCard),
      matching: find.byWidgetPredicate(
          (Widget w) => w is Semantics && w.container && w.excludeSemantics),
    )
    .first;

/// The label of the card's one Semantics node.
String cardLabel(WidgetTester tester) =>
    tester.getSemantics(cardSemantics()).label;

/// Whether the card's Semantics is a button (SC-09).
bool? cardIsButton(WidgetTester tester) =>
    tester.widget<Semantics>(cardSemantics()).properties.button;

double cardHeight(WidgetTester tester) =>
    tester.getSize(find.byType(SummaryCard)).height;

TextStyle styleOf(WidgetTester tester, String text) => tester
    .widget<RichText>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)))
    .text
    .style!;

void main() {
  group('SC-02 asserts (HI-03, HI-04, HI-09; SC-10 item 1)', () {
    test('three rows', () {
      expect(
        () => SummaryCard.hero(
          joins: joins,
          placement: SummaryPlacement.homeBalance,
          label: 'Total',
          hero: moneyHero('1'),
          rows: <SummaryRowVM>[row('a', '1'), row('b', '2'), row('c', '3')],
        ),
        throwsAssertionError,
      );
    });

    test('a four-word title; NBSP splits, ZWNJ does not', () {
      expect(() => SummaryCard.number(joins: joins, title: 'one two three four', value: moneyHero('1')),
          throwsAssertionError);
      expect(() => SummaryCard.number(joins: joins, title: 'one two three four', value: moneyHero('1')),
          throwsAssertionError);
      expect(summaryWordCount('one‌two three four'), 3);
      expect(summaryWordCount('  one two three '), 3);
      expect(SummaryCard.number(joins: joins, title: 'one two three', value: moneyHero('1')),
          isA<SummaryCard>());
    });

    test('fraction above 1 without statusText', () {
      expect(
        () => SummaryCard.number(
          joins: joins,
          title: 'Spent',
          value: moneyHero('1'),
          progress: const SummaryProgress(fraction: 1.2, semanticLabel: 'p'),
        ),
        throwsAssertionError,
      );
      expect(
        SummaryCard.number(
          joins: joins,
          title: 'Spent',
          value: moneyHero('1'),
          progress: const SummaryProgress(
              fraction: 1.2, semanticLabel: 'p', statusText: 'over'),
        ),
        isA<SummaryCard>(),
      );
    });

    test('an unlabelled row beside a labelled one; finePrint with labels', () {
      expect(
        () => SummaryCard.hero(
          joins: joins,
          placement: SummaryPlacement.homeBalance,
          label: 'Total',
          hero: moneyHero('1'),
          rows: <SummaryRowVM>[row('a', '1'), row(null, '2')],
        ),
        throwsAssertionError,
      );
      expect(
        () => SummaryCard.hero(
          joins: joins,
          placement: SummaryPlacement.homeBalance,
          label: 'Total',
          hero: moneyHero('1'),
          rows: <SummaryRowVM>[row('a', '1')],
          finePrint: '+1',
        ),
        throwsAssertionError,
      );
    });
  });

  group('SC-10 item 2: heights at width 360, scale 1.0', () {
    Future<double> hero(WidgetTester tester, SummaryPlacement placement,
        {int rows = 0, bool fine = false, double window = 360}) async {
      await tester.pumpWidget(host(
        SummaryCard.hero(
          joins: joins,
          placement: placement,
          label: 'Total',
          hero: moneyHero('1,250'),
          rows: <SummaryRowVM>[
            for (int i = 0; i < rows; i++) row(fine ? null : 'Row $i', '9,000'),
          ],
          finePrint: fine ? '+1 more' : null,
        ),
        windowWidth: window,
      ));
      expect(tester.takeException(), isNull);
      return cardHeight(tester);
    }

    testWidgets('homeBalance: 116 / 148 / 172', (WidgetTester tester) async {
      expect(await hero(tester, SummaryPlacement.homeBalance), 116);
      expect(await hero(tester, SummaryPlacement.homeBalance, rows: 1), 148);
      expect(await hero(tester, SummaryPlacement.homeBalance, rows: 2), 172);
    });

    testWidgets('moduleHero Compact: 92 / 124 / 148',
        (WidgetTester tester) async {
      expect(await hero(tester, SummaryPlacement.moduleHero), 92);
      expect(await hero(tester, SummaryPlacement.moduleHero, rows: 1), 124);
      expect(await hero(tester, SummaryPlacement.moduleHero, rows: 2), 148);
    });

    testWidgets('moduleHero Expanded and Large: 102 / 134 / 158',
        (WidgetTester tester) async {
      for (final double w in <double>[
        DesignTokens.layoutExpanded.minWidth,
        DesignTokens.layoutLarge.minWidth,
      ]) {
        expect(await hero(tester, SummaryPlacement.moduleHero, window: w), 102);
        expect(await hero(tester, SummaryPlacement.moduleHero, rows: 1, window: w),
            134);
        expect(await hero(tester, SummaryPlacement.moduleHero, rows: 2, window: w),
            158);
      }
    });

    testWidgets('finePrint adds 24', (WidgetTester tester) async {
      expect(await hero(tester, SummaryPlacement.homeBalance, rows: 2, fine: true),
          172 + 24);
    });

    testWidgets('number: 96, +28 comparison, +16 progress, +28 status',
        (WidgetTester tester) async {
      Future<double> number({
        String? comparison,
        SummaryProgress? progress,
      }) async {
        await tester.pumpWidget(host(SummaryCard.number(
          joins: joins,
          title: 'Spent',
          value: moneyHero('9,000'),
          comparisonText: comparison,
          progress: progress,
        )));
        expect(tester.takeException(), isNull);
        return cardHeight(tester);
      }

      expect(await number(), 96);
      expect(await number(comparison: '12% less'), 96 + 28);
      expect(
          await number(
              progress: const SummaryProgress(fraction: 0.6, semanticLabel: 'p')),
          96 + 16);
      expect(
          await number(
            comparison: '12% less',
            progress: const SummaryProgress(
                fraction: 1.5, semanticLabel: 'p', statusText: 'over'),
          ),
          96 + 28 + 16 + 28);
    });
  });

  group('SC-01, SC-03, SC-10 item 3: frame, roles and colours', () {
    testWidgets('hero number key, label role, number role by placement',
        (WidgetTester tester) async {
      for (final String theme in DesignTokens.colorsByTheme.keys) {
        final TokenColors c = DesignTokens.colorsByTheme[theme]!;
        await tester.pumpWidget(host(
          SummaryCard.hero(
            joins: joins,
            placement: SummaryPlacement.homeBalance,
            label: 'Total',
            hero: moneyHero('1,250'),
          ),
          theme: theme,
        ));
        expect(find.byKey(const ValueKey<String>('summary-hero-number')),
            findsOneWidget);
        final CurrencyAmount amount =
            tester.widget<CurrencyAmount>(find.byType(CurrencyAmount));
        expect(amount.role.fontSize, DesignTokens.textDisplay.size);
        final TextStyle label = styleOf(tester, 'Total');
        expect(label.fontSize, DesignTokens.textLabel.size);
        expect(label.color, c.textSecondary);
        final BoxDecoration frame = tester
            .widget<DecoratedBox>(find
                .descendant(
                    of: find.byType(SummaryCard),
                    matching: find.byType(DecoratedBox))
                .first)
            .decoration as BoxDecoration;
        expect(frame.color, c.surface);
        expect((frame.border! as Border).top.color, c.border);
        expect((frame.border! as Border).top.width, 1);
        expect(frame.borderRadius,
            BorderRadius.circular(DesignTokens.radiusLg));
        expect(frame.boxShadow, isNull);
        final Padding pad = tester.widget<Padding>(find
            .descendant(of: find.byType(SummaryCard), matching: find.byType(Padding))
            .first);
        expect(pad.padding, const EdgeInsets.all(DesignTokens.space4));
      }
    });

    test('summaryHeroRole (SC-03, HI-07)', () {
      expect(summaryHeroRole(SummaryPlacement.homeBalance, 1400),
          DesignTokens.textDisplay);
      expect(summaryHeroRole(SummaryPlacement.moduleHero, 360),
          DesignTokens.textTitle);
      expect(
          summaryHeroRole(SummaryPlacement.moduleHero,
              DesignTokens.layoutMedium.maxWidth!),
          DesignTokens.textTitle);
      expect(
          summaryHeroRole(SummaryPlacement.moduleHero,
              DesignTokens.layoutExpanded.minWidth),
          DesignTokens.textHeading);
    });

    testWidgets('number card: title-sm title in text-secondary, value title-sm',
        (WidgetTester tester) async {
      const TokenColors c = DesignTokens.colorsIvory;
      await tester.pumpWidget(host(SummaryCard.number(
        joins: joins,
        title: 'Spent',
        value: moneyHero('9,000'),
        comparisonText: '12% less',
      )));
      final TextStyle title = styleOf(tester, 'Spent');
      expect(title.fontSize, DesignTokens.textTitleSm.size);
      expect(title.color, c.textSecondary);
      expect(tester.widget<CurrencyAmount>(find.byType(CurrencyAmount)).role.fontSize,
          DesignTokens.textTitleSm.size);
      final TextStyle cmp = styleOf(tester, '12% less');
      expect(cmp.fontSize, DesignTokens.textBodySm.size);
      expect(cmp.color, c.textSecondary);
    });

    testWidgets('count hero: number and unit, key present',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(SummaryCard.hero(
        joins: joins,
        placement: SummaryPlacement.moduleHero,
        label: 'Tasks',
        hero: const HeroValue.count(
            numberText: '3', unitText: 'tasks', spokenText: '3 tasks'),
      )));
      expect(find.byKey(const ValueKey<String>('summary-hero-number')),
          findsOneWidget);
      expect(find.byType(CurrencyAmount), findsNothing);
      expect(find.text('tasks'), findsOneWidget);
      expect(cardHeight(tester), 92);
    });
  });

  group('SC-05, SC-10 item 5: four currencies', () {
    testWidgets('one hero number, two unlabelled rows, the fine print',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(SummaryCard.hero(
        joins: joins,
        placement: SummaryPlacement.homeBalance,
        label: 'By currency',
        hero: moneyHero('1,250'),
        rows: <SummaryRowVM>[
          SummaryRowVM.money(money: latin('1,200', unit: 'USD')),
          SummaryRowVM.money(money: latin('300', unit: 'EUR')),
        ],
        finePrint: '+1 more',
        onTap: () {},
      )));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey<String>('summary-hero-number')),
          findsOneWidget);
      expect(find.byType(CurrencyAmount), findsNWidgets(3));
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('EUR'), findsOneWidget);
      expect(find.text('+1 more'), findsOneWidget);
      final TextStyle fine = styleOf(tester, '+1 more');
      expect(fine.fontSize, DesignTokens.textCaption.size);
      expect(cardHeight(tester), 172 + 24);
    });
  });

  group('SC-07, SC-10 item 6: interaction', () {
    testWidgets('tappable: button, onTap once on tap, Enter and Space',
        (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      int taps = 0;
      await tester.pumpWidget(host(SummaryCard.hero(
        joins: joins,
        placement: SummaryPlacement.homeBalance,
        label: 'Total',
        hero: moneyHero('1,250'),
        onTap: () => taps++,
      )));
      expect(find.byType(InkWell), findsNothing);
      expect(cardIsButton(tester), isTrue);

      await tester.tap(find.byType(SummaryCard));
      expect(taps, 1);

      Focus.of(tester.element(find.byType(GestureDetector))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(taps, 3);
      h.dispose();
    });

    testWidgets('not tappable: no InkWell, no focus, no button flag',
        (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      await tester.pumpWidget(host(SummaryCard.hero(
        joins: joins,
        placement: SummaryPlacement.homeBalance,
        label: 'Total',
        hero: moneyHero('1,250'),
      )));
      expect(find.byType(InkWell), findsNothing);
      expect(find.byType(GestureDetector), findsNothing);
      expect(find.byType(FocusableActionDetector), findsNothing);
      expect(cardIsButton(tester), isFalse);
      h.dispose();
    });
  });

  group('SC-09 Semantics; ADVISOR_REPLY-013 Action 4', () {
    testWidgets('one node, parts in order, joined by FMX-10 / FMX-11 (SE-21)',
        (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      await tester.pumpWidget(host(SummaryCard.hero(
        joins: joins,
        placement: SummaryPlacement.homeBalance,
        label: 'Total',
        hero: moneyHero('125,000', spoken: 'hero spoken'),
        rows: <SummaryRowVM>[
          row('Income', '9,000', spoken: 'income spoken'),
          row('Expense', '4,000', spoken: 'expense spoken'),
        ],
      )));
      expect(
        cardLabel(tester),
        'Total | hero spoken | Income = income spoken | Expense = expense spoken',
      );
      expect(find.bySemanticsLabel('Income'), findsNothing);
      h.dispose();
    });

    testWidgets('fraction > 1: the status is drawn and spoken exactly once',
        (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      await tester.pumpWidget(host(SummaryCard.number(
        joins: joins,
        title: 'Spent',
        value: moneyHero('9,000', spoken: 'value spoken'),
        comparisonText: '12% more',
        progress: const SummaryProgress(
            fraction: 1.4, semanticLabel: '140% used', statusText: 'over budget'),
      )));
      final String label = cardLabel(tester);
      expect(label, 'Spent | value spoken | 12% more | 140% used | over budget');
      expect('over budget'.allMatches(label), hasLength(1));
      expect(find.text('over budget'), findsOneWidget);
      final TextStyle status = styleOf(tester, 'over budget');
      expect(status.color, DesignTokens.colorsIvory.danger);
      expect(status.fontSize, DesignTokens.textBodySm.size);
      h.dispose();
    });
  });

  group('SC-09 joins from the catalog (T-060; FMX-10, FMX-11; KN-06)', () {
    test('LabelJoins.join folds left in order', () {
      expect(joins.join(<String>[]), '');
      expect(joins.join(<String>['a']), 'a');
      expect(joins.join(<String>['a', 'b', 'c']), 'a | b | c');
    });

    test('labelJoinsFa() is FMX-10 and FMX-11', () {
      final LabelJoins fa = labelJoinsFa();
      expect(fa.join(<String>['a', 'b', 'c']), 'a\u061B b\u061B c');
      expect(fa.labelled(title: 'Income', value: 'x'), 'Income: x');
    });

    testWidgets('a hero card with the Persian joins', (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      await tester.pumpWidget(host(SummaryCard.hero(
        placement: SummaryPlacement.homeBalance,
        label: 'Total',
        hero: moneyHero('125,000', spoken: 'hero spoken'),
        joins: labelJoinsFa(),
        rows: <SummaryRowVM>[
          row('Income', '9,000', spoken: 'income spoken'),
          row('Expense', '4,000', spoken: 'expense spoken'),
        ],
      )));
      expect(
        cardLabel(tester),
        'Total\u061B hero spoken\u061B Income: income spoken\u061B '
        'Expense: expense spoken',
      );
      expect(cardLabel(tester), isNot(contains('\n')));
      h.dispose();
    });
  });

  group('SC-06 progress bar', () {
    test('progressFillWidth: clamp, minimum space-2', () {
      expect(progressFillWidth(0, 300), 0);
      expect(progressFillWidth(-1, 300), 0);
      expect(progressFillWidth(double.nan, 300), 0);
      expect(progressFillWidth(0.5, 300), 150);
      expect(progressFillWidth(0.001, 300), DesignTokens.space2);
      expect(progressFillWidth(1, 300), 300);
      expect(progressFillWidth(2.5, 300), 300);
    });

    testWidgets('track ring-track, fill primary from start, 8px high',
        (WidgetTester tester) async {
      for (final TextDirection dir in TextDirection.values) {
        await tester.pumpWidget(host(
          SummaryCard.number(
            joins: joins,
            title: 'Spent',
            value: moneyHero('9,000'),
            progress: const SummaryProgress(fraction: 0.25, semanticLabel: 'p'),
          ),
          dir: dir,
        ));
        final Finder track =
            find.byKey(const ValueKey<String>('summary-progress-track'));
        final Finder fill =
            find.byKey(const ValueKey<String>('summary-progress-fill'));
        final Rect t = tester.getRect(track);
        final Rect f = tester.getRect(fill);
        expect(t.height, DesignTokens.space2);
        expect(t.width, 360 - 2 * DesignTokens.space4);
        expect(f.width, t.width * 0.25);
        if (dir == TextDirection.rtl) {
          expect(f.right, t.right);
        } else {
          expect(f.left, t.left);
        }
        expect(
            (tester.widget<DecoratedBox>(track).decoration as BoxDecoration).color,
            DesignTokens.colorsIvory.ringTrack);
        final BoxDecoration fd = tester
            .widget<DecoratedBox>(
                find.descendant(of: fill, matching: find.byType(DecoratedBox)))
            .decoration as BoxDecoration;
        expect(fd.color, DesignTokens.colorsIvory.primary);
      }
    });
  });

  group('SC-04 row at large text scale (T-061 interim, ESC-015)', () {
    test('summaryRowInline: fits, does not fit, unbounded', () {
      expect(
          summaryRowInline(labelWordWidth: 50, valueWidth: 100, maxWidth: 200),
          isTrue);
      expect(
          summaryRowInline(
              labelWordWidth: 50,
              valueWidth: 200 - 50 - DesignTokens.space2,
              maxWidth: 200),
          isTrue);
      expect(
          summaryRowInline(
              labelWordWidth: 50,
              valueWidth: 200 - 50 - DesignTokens.space2 + 1,
              maxWidth: 200),
          isFalse);
      expect(
          summaryRowInline(
              labelWordWidth: 500, valueWidth: 500, maxWidth: double.infinity),
          isTrue);
    });

    testWidgets('scale 1.0: label and value share one line',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(SummaryCard.hero(
        joins: joins,
        placement: SummaryPlacement.homeBalance,
        label: 'Total',
        hero: moneyHero('1'),
        rows: <SummaryRowVM>[row('In', '12,000,000')],
      )));
      expect(
          tester.getCenter(find.text('In')).dy,
          moreOrLessEquals(tester
              .getCenter(find.textContaining('12,000,000', findRichText: true).first)
              .dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('scale 2.0 at 360: no overflow; the value goes below the label',
        (WidgetTester tester) async {
      // 264 is the row width inside the Style Guide at Compact 360 (page and
      // subsection padding), where T-061's CI run found the overflow.
      await tester.pumpWidget(host(
        MediaQuery(
          data: const MediaQueryData(
              size: Size(360, 800), textScaler: TextScaler.linear(2)),
          child: SummaryCard.hero(
            joins: joins,
            placement: SummaryPlacement.homeBalance,
            label: 'Total',
            hero: moneyHero('1'),
            rows: <SummaryRowVM>[
              row('In this month', '12,000,000'),
              row('Out this month', '1,760,000'),
            ],
          ),
        ),
        cardWidth: 264 + 2 * DesignTokens.space4,
      ));
      expect(tester.takeException(), isNull);
      expect(
          tester.getTopLeft(find.textContaining('12,000,000', findRichText: true).first).dy,
          greaterThan(tester.getBottomLeft(find.text('In this month')).dy - 1));
    });
  });
}
