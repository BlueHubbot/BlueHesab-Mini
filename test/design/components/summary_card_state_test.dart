// T-083: SummaryCard hero in the `empty` state (7-5 states table; SC-01,
// SC-02, ST-05, ST-11; HM-03). Texts are Latin so widths do not depend on
// how the test font draws Persian (MC-17 applies to lib/ only).

import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/components/currency_amount.dart';
import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// One line at s = 2.0 inside 360 − 2 × 16.
const String message = 'No data.';
const String label = 'Create';

Widget host(Widget child, {double scale = 1.0}) => MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: Theme(
        data: ThemeData(extensions: <ThemeExtension<dynamic>>[
          const AppColors(DesignTokens.colorsIvory),
        ]),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 360, child: child),
          ),
        ),
      ),
    );

SummaryCard emptyCard({VoidCallback? onPressed}) => SummaryCard.heroState(
      placement: SummaryPlacement.homeBalance,
      state: CardState.empty,
      stateContent: StateVM.empty(
        title: message,
        action: onPressed == null
            ? null
            : StateAction(label: label, onPressed: onPressed),
      ),
    );

void main() {
  group('7-5 empty: frame + EmptyState small (SC-01, ST-05, table 7-12-b)', () {
    // (scale, message only, message and button): 32 + table 7-12-b.
    const List<(double, double, double)> expected = <(double, double, double)>[
      (1.0, 60, 116),
      (1.5, 74, 135),
      (2.0, 88, 160),
    ];
    for (final (double s, double plain, double withButton) in expected) {
      testWidgets('s = $s: $plain without, $withButton with the button',
          (tester) async {
        await tester.pumpWidget(host(emptyCard(), scale: s));
        expect(tester.getSize(find.byType(SummaryCard)).height, plain);
        await tester.pumpWidget(host(emptyCard(onPressed: () {}), scale: s));
        expect(tester.getSize(find.byType(SummaryCard)).height, withButton);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('space-4 around the block; CM-12 frame', (tester) async {
      await tester.pumpWidget(host(emptyCard()));
      final Rect card = tester.getRect(find.byType(SummaryCard));
      final Rect block = tester.getRect(find.byType(EmptyState));
      expect(block.top - card.top, DesignTokens.space4);
      expect(card.right - block.right, DesignTokens.space4);
      expect(block.left - card.left, DesignTokens.space4);
      final DecoratedBox frame = tester.widget<DecoratedBox>(find
          .descendant(
              of: find.byType(SummaryCard), matching: find.byType(DecoratedBox))
          .first);
      final BoxDecoration d = frame.decoration as BoxDecoration;
      expect(d.color, DesignTokens.colorsIvory.surface);
      expect(d.boxShadow, isNull);
      expect(d.borderRadius, BorderRadius.circular(DesignTokens.radiusLg));
    });

    testWidgets('no label, no number; only the state button works',
        (tester) async {
      int taps = 0;
      await tester.pumpWidget(host(emptyCard(onPressed: () => taps++)));
      expect(find.byType(CurrencyAmount), findsNothing);
      expect(find.byKey(const ValueKey<String>('summary-hero-number')),
          findsNothing);
      expect(find.text(message), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      expect(taps, 1);
      // The card itself is not a button (7-5 states table): the only
      // focus target is the AppButton's own.
      expect(find.byType(FocusableActionDetector), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(AppButton),
              matching: find.byType(FocusableActionDetector)),
          findsOneWidget);
    });

    testWidgets('ST-11: the message is readable by assistive technology',
        (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(host(emptyCard()));
      expect(find.bySemanticsLabel(message), findsOneWidget);
      handle.dispose();
    });
  });

  group('SC-02 asserts', () {
    test('ready is not a heroState', () {
      expect(
          () => SummaryCard.heroState(
                placement: SummaryPlacement.homeBalance,
                state: CardState.ready,
                stateContent: const StateVM.empty(title: message),
              ),
          throwsAssertionError);
    });

    test('loading and error wait for their components (T-083)', () {
      for (final CardState s in <CardState>[CardState.loading, CardState.error]) {
        expect(
            () => SummaryCard.heroState(
                  placement: SummaryPlacement.homeBalance,
                  state: s,
                  stateContent: const StateVM.empty(title: message),
                ),
            throwsAssertionError);
      }
    });

    test('empty takes StateVM.empty, not an error model', () {
      expect(
          () => SummaryCard.heroState(
                placement: SummaryPlacement.homeBalance,
                state: CardState.empty,
                stateContent: StateVM.error(
                  title: message,
                  retry: StateAction(label: label, onPressed: () {}),
                ),
              ),
          throwsAssertionError);
    });
  });
}
