// T-061 widget tests of the Style Guide components section (T-065: W-03,
// W-06 cards; T-081: AppButton, EmptyState): SGX-09 title,
// table 7-0 order, every table 10-3-a sample under its SG-06 key in both
// datasets (SG-06, SG-07), the HM-03 card's SC-09 label from FMX-10/FMX-11,
// the SGX-05 digits and the theme control reaching the components (TK-03).

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/app/label_joins_fa.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/design/components/label_joins.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/fixtures/app_fixtures.dart';
import 'package:bluehesab_mini/style_guide/src/sg_components.dart';
import 'package:bluehesab_mini/style_guide/src/sg_text.dart';
import 'package:bluehesab_mini/style_guide/style_guide_main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder _key(String k) => find.byKey(ValueKey<String>(k));

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.tap(_key(key));
  await tester.pump();
}

/// The SummaryCard's own Semantics node under the sample [key] (SC-09).
String _cardLabel(WidgetTester tester, String key) {
  final Finder node = find
      .descendant(
        of: find.descendant(
            of: _key(key), matching: find.byType(SummaryCard)),
        matching: find.byWidgetPredicate(
            (Widget w) => w is Semantics && w.container && w.excludeSemantics),
      )
      .first;
  return tester.getSemantics(node).label;
}

void main() {
  testWidgets('SGX-09 title after the tokens section; table 7-0 order',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    expect(find.text(sgxComponents), findsOneWidget);
    final double tokens =
        tester.getTopLeft(find.byKey(const ValueKey<String>('sg.section.tokens'))).dy;
    final double components = tester
        .getTopLeft(_key('sg.section.components.title'))
        .dy;
    final double button = tester.getTopLeft(_key('sg.component.AppButton')).dy;
    final double amount = tester.getTopLeft(_key('sg.component.CurrencyAmount')).dy;
    final double card = tester.getTopLeft(_key('sg.component.SummaryCard')).dy;
    expect(tokens < components, isTrue);
    expect(components < button, isTrue);
    expect(button < amount, isTrue, reason: 'table 7-0: 7-2 before 7-4');
    expect(amount < card, isTrue);
    final double empty = tester.getTopLeft(_key('sg.component.EmptyState')).dy;
    final double header = tester.getTopLeft(_key('sg.component.PageHeader')).dy;
    expect(card < empty, isTrue, reason: 'table 7-0: 7-5 before 7-12');
    expect(empty < header, isTrue, reason: 'table 7-0: 7-12 before 7-15');
    expect(tester.takeException(), isNull);
  });

  testWidgets('normal: every table 10-3-a sample under its SG-06 key',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    for (final String k in sgComponentKeys(worst: false)) {
      expect(_key(k), findsOneWidget, reason: k);
    }
    for (final String k in sgComponentKeys(worst: true)) {
      expect(_key(k), findsNothing, reason: k);
    }
  });

  testWidgets('worst (SGX-06): W-01…W-04 at every CA-02 step, IRR compact, '
      'W-06 three and five currencies, W-01 at scale 2.0',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.worst');
    final List<String> keys = sgComponentKeys(worst: true);
    // 4 amounts x 6 steps + 3 IRR compact (T-065: W-03 has no compact
    // form, T-064 non-goal) + 3 cards (W-06 three, W-06 five, W-01 x2.0)
    // + 1 PageHeader (long title x2.0, T-078) + 2 AppButton (146 px x2.0)
    // + 1 EmptyState (small x2.0, T-081).
    expect(keys.length, 4 * sgAmountSteps.length + 3 + 3 + 1 + 2 + 1);
    expect(keys, isNot(contains('sg.CurrencyAmount.w03.compact.worst')));
    for (final String k in keys) {
      expect(_key(k), findsOneWidget, reason: k);
    }
    for (final String k in sgComponentKeys(worst: false)) {
      expect(_key(k), findsNothing, reason: k);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('HM-03 card: «موجودی کل», SC-09 label folded with FMX-10/FMX-11',
      (WidgetTester tester) async {
    final SemanticsHandle h = tester.ensureSemantics();
    await tester.pumpWidget(const StyleGuideApp());
    const String key = 'sg.SummaryCard.ready.normal';
    expect(
        find.descendant(of: _key(key), matching: find.text(CopyFa.hmx03Label)),
        findsOneWidget);

    final MoneyFormatter f = MoneyFormatter(
      unit: RialDisplayUnit.toman,
      digits: DigitSet.persian,
      words: formatterWordsFa(),
    );
    final FixtureStatedTotals t = normalSet.statedTotals!;
    MoneyVM vm(FixtureAmount a) => f(Money(a.minor, Currency.irr));
    final LabelJoins j = labelJoinsFa();
    final String expected = j.join(<String>[
      CopyFa.hmx03Label,
      vm(t.totalBalance).semanticsLabel,
      j.labelled(
          title: CopyFa.hmx03MonthIncome,
          value: vm(t.monthIncome).semanticsLabel),
      j.labelled(
          title: CopyFa.hmx03MonthExpense,
          value: vm(t.monthExpense).semanticsLabel),
    ]);
    expect(_cardLabel(tester, key), expected);
    h.dispose();
  });

  testWidgets('W-03: exact dollar amount in both digit sets (T-065, T-064)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.worst');
    for (final String step in sgAmountSteps) {
      const String persian = '۱٬۲۳۴٬۵۶۷٬۸۹۰٬۱۲۳٬۴۵۶٫۷۸';
      final String key = 'sg.CurrencyAmount.w03.$step.worst';
      expect(
          find.descendant(
              of: _key(key),
              matching: find.textContaining(persian, findRichText: true)),
          findsWidgets,
          reason: key);
      expect(
          find.descendant(
              of: _key(key),
              matching: find.textContaining('دلار', findRichText: true)),
          findsWidgets,
          reason: key);
    }
    await _tap(tester, 'sg.control.latin');
    expect(
        find.descendant(
            of: _key('sg.CurrencyAmount.w03.display.worst'),
            matching: find.textContaining('1,234,567,890,123,456.78',
                findRichText: true)),
        findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('W-06 IN-7 cards: label by currency, unlabelled rows, '
      '«+۲ ارز دیگر», SC-09 label', (WidgetTester tester) async {
    final SemanticsHandle h = tester.ensureSemantics();
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.worst');

    final MoneyFormatter f = MoneyFormatter(
      unit: RialDisplayUnit.toman,
      digits: DigitSet.persian,
      words: formatterWordsFa(),
    );
    String spoken(FixtureAmount a) =>
        f(Money(a.minor, Currency.fromCode(a.currency)!)).semanticsLabel;
    final LabelJoins j = labelJoinsFa();
    final List<FixtureAmount> three = WorstSet.w06ThreeCurrencies;
    final List<String> parts = <String>[
      CopyFa.hmx03LabelByCurrency,
      for (final FixtureAmount a in three) spoken(a),
    ];

    for (final String key in <String>[
      'sg.SummaryCard.w06Three.worst',
      'sg.SummaryCard.w06Five.worst',
    ]) {
      await tester.ensureVisible(_key(key));
      Finder inCard(String text) => find.descendant(
          of: _key(key), matching: find.textContaining(text, findRichText: true));
      expect(inCard(CopyFa.hmx03LabelByCurrency), findsWidgets, reason: key);
      // IN-7: no income/expense rows in the multi-currency card.
      expect(inCard(CopyFa.hmx03MonthIncome), findsNothing, reason: key);
      expect(inCard(CopyFa.hmx03MonthExpense), findsNothing, reason: key);
      // Euro row (W-06) is drawn; pound and dirham never are (at most 3).
      expect(inCard('۸۷۶٬۵۴۳٫۲۱'), findsWidgets, reason: key);
      expect(inCard('۱٬۲۳۴٫۵۶'), findsNothing, reason: key);
      expect(inCard('۹۸٬۷۶۵٫۴۳'), findsNothing, reason: key);
    }

    final String more = CopyFa.hmx03MoreCurrencies(n: '۲');
    expect(_cardLabel(tester, 'sg.SummaryCard.w06Three.worst'), j.join(parts));
    expect(_cardLabel(tester, 'sg.SummaryCard.w06Five.worst'),
        j.join(<String>[...parts, more]));
    expect(
        find.descendant(
            of: _key('sg.SummaryCard.w06Five.worst'),
            matching: find.text(more)),
        findsOneWidget);
    expect(
        find.descendant(
            of: _key('sg.SummaryCard.w06Three.worst'),
            matching: find.text(more)),
        findsNothing);
    expect(tester.takeException(), isNull);
    h.dispose();
  });

  testWidgets('SGX-05 Latin digits reach the formatter (DS-05, NM-01)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    const String key = 'sg.CurrencyAmount.display.normal';
    Finder digits(String s) => find.descendant(
        of: _key(key), matching: find.textContaining(s, findRichText: true));
    expect(digits('۴۰٬۲۵۰٬۰۰۰'), findsWidgets);
    expect(digits('40,250,000'), findsNothing);
    await _tap(tester, 'sg.control.latin');
    expect(digits('40,250,000'), findsWidgets);
    expect(digits('۴۰٬۲۵۰٬۰۰۰'), findsNothing);
  });

  testWidgets('theme control reaches the components through AppColors (TK-03)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    for (final String theme in DesignTokens.themeIds) {
      await _tap(tester, 'sg.control.theme.$theme');
      final BuildContext inside =
          tester.element(_key('sg.SummaryCard.ready.normal'));
      expect(Theme.of(inside).extension<AppColors>()!.tokens,
          same(DesignTokens.colorsByTheme[theme]),
          reason: theme);
    }
  });
}
