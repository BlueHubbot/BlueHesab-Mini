// T-062: SC-10 item 7 (ESC-015 → ADVISOR_REPLY-015 Decision A, SE-22).
// The exact HM-03 row the Advisor names — label from the catalog
// (`CopyFa.hmx03MonthIncome`) and value from the real central formatter
// (toman, Persian digits, `formatterWordsFa()`), so the row reads
// «درآمد این ماه / ۱۲٬۰۰۰٬۰۰۰ تومان» without a literal in the test. The
// assertions compare positions (same line / next line), not pixel widths, so
// they do not depend on the test font's glyph metrics beyond "fits at 1.0,
// does not fit at 2.0".

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/app/label_joins_fa.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final MoneyFormatter _toman = MoneyFormatter(
  unit: RialDisplayUnit.toman,
  digits: DigitSet.persian,
  words: formatterWordsFa(),
);

MoneyVM _format(BigInt minor) => _toman(Money.rial(minor));

/// 12,000,000 toman = 120,000,000 rial (minor units, BigInt).
final BigInt _income = BigInt.from(120000000);

Widget _card(double scale) => MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: Theme(
        data: ThemeData(extensions: <ThemeExtension<dynamic>>[
          AppColors(DesignTokens.colorsByTheme['ivory']!),
        ]),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: 360,
              child: SummaryCard.hero(
                joins: labelJoinsFa(),
                placement: SummaryPlacement.homeBalance,
                label: CopyFa.hmx03Label,
                hero: HeroValue.money(minor: _income, format: _format),
                rows: <SummaryRowVM>[
                  SummaryRowVM.money(
                      label: CopyFa.hmx03MonthIncome, money: _format(_income)),
                ],
              ),
            ),
          ),
        ),
      ),
    );

Finder _label() => find.text(CopyFa.hmx03MonthIncome);

/// The row's value: the formatted number inside the row (the hero shows the
/// same number, so take the last match in paint order, which is the row).
Finder _value() =>
    find.textContaining(_format(_income).numberText, findRichText: true).last;

void main() {
  group('SC-10 item 7: HM-03 support row at 360 (SE-22)', () {
    test('the row is the one ADVISOR_REPLY-015 names', () {
      // Guard: the formatter still gives a Persian-digit toman value.
      final MoneyVM vm = _format(_income);
      expect(vm.numberText, contains('۱۲'));
      expect(vm.unitText, isNotEmpty);
    });

    testWidgets('scale 2.0: the value stacks below the label, no overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(_card(2));
      expect(tester.takeException(), isNull);
      expect(_label(), findsOneWidget);
      expect(tester.getTopLeft(_value()).dy,
          greaterThan(tester.getBottomLeft(_label()).dy - 1));
    });

    testWidgets('scale 1.0: label and value stay on one line',
        (WidgetTester tester) async {
      await tester.pumpWidget(_card(1));
      expect(tester.takeException(), isNull);
      expect(tester.getCenter(_label()).dy,
          moreOrLessEquals(tester.getCenter(_value()).dy, epsilon: 1));
    });
  });
}
