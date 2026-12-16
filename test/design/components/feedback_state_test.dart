// T-080: EmptyState v0, size small (7-12: table 7-12-a column small,
// table 7-12-b small rows; ST-04, ST-05, ST-10, ST-11, ST-12; ST-13 items
// 1, 2, 3, 9 and 10 for this slice). Texts are Latin so widths do not
// depend on how the test font draws Persian (MC-17 applies to lib/ only).

import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

// Short enough to stay on one line at s = 2.0 (8 × 32 px < 360).
const String message = 'No data.';
const String label = 'Create';

Widget host(
  Widget child, {
  double width = 360,
  double scale = 1.0,
  String theme = 'ivory',
  TextDirection direction = TextDirection.rtl,
}) =>
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: Theme(
        data: ThemeData(extensions: <ThemeExtension<dynamic>>[
          AppColors(DesignTokens.colorsByTheme[theme]!),
        ]),
        child: Directionality(
          textDirection: direction,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );

EmptyState small({VoidCallback? onPressed, String text = message}) =>
    EmptyState(
      size: StateSize.small,
      vm: StateVM.empty(
        title: text,
        action: onPressed == null
            ? null
            : StateAction(label: label, onPressed: onPressed),
      ),
    );

Size blockSize(WidgetTester tester) =>
    tester.getSize(find.byType(EmptyState));

/// Widgets of [type] inside the block but outside its AppButton.
int ownCount(WidgetTester tester, Type type) {
  final int all = find
      .descendant(of: find.byType(EmptyState), matching: find.byType(type))
      .evaluate()
      .length;
  final int inButton = find
      .descendant(of: find.byType(AppButton), matching: find.byType(type))
      .evaluate()
      .length;
  return all - inButton;
}

void main() {
  group('table 7-12-b: small heights at width 360 (ST-13 item 1)', () {
    const List<(double, double, double)> expected = <(double, double, double)>[
      (1.0, 28, 84),
      (1.5, 42, 103),
      (2.0, 56, 128),
    ];
    for (final (double s, double msg, double withButton) in expected) {
      testWidgets('s = $s: message $msg, with button $withButton',
          (WidgetTester tester) async {
        await tester.pumpWidget(host(small(), scale: s));
        expect(blockSize(tester), Size(360, msg));

        await tester.pumpWidget(host(small(onPressed: () {}), scale: s));
        expect(blockSize(tester), Size(360, withButton));
      });
    }

    testWidgets('intermediate scale rounds the message line up',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(small(), scale: 1.3));
      // 28 × 1.3 = 36.4 → 37.
      expect(blockSize(tester).height, 37);
    });
  });

  group('table 7-12-a: look (ST-13 item 3)', () {
    for (final String theme in DesignTokens.themeIds) {
      testWidgets('$theme: message body in text-secondary, start aligned',
          (WidgetTester tester) async {
        await tester.pumpWidget(host(small(), theme: theme));
        final Text text = tester.widget<Text>(find.text(message));
        expect(text.style!.color,
            DesignTokens.colorsByTheme[theme]!.textSecondary);
        expect(text.style!.fontSize, DesignTokens.textBody.size);
        expect(text.textAlign, TextAlign.start);
        expect(text.maxLines, isNull);
        expect(text.overflow, isNull);
      });
    }

    testWidgets('no icon, frame, gradient or shadow in the block',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(small(onPressed: () {})));
      expect(ownCount(tester, Icon), 0);
      expect(ownCount(tester, DecoratedBox), 0);
      expect(ownCount(tester, Container), 0);
      expect(ownCount(tester, PhysicalModel), 0);
    });

    testWidgets('button: AppButton secondary md, space-3 below the message',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(small(onPressed: () {})));
      final AppButton button = tester.widget<AppButton>(find.byType(AppButton));
      expect(button.variant, AppButtonVariant.secondary);
      expect(button.size, AppButtonSize.md);
      expect(button.label, label);
      final double gap = tester.getTopLeft(find.byKey(AppButton.targetKey)).dy -
          tester.getBottomLeft(find.byKey(EmptyState.messageKey)).dy;
      expect(gap, DesignTokens.space3);
    });

    testWidgets('no action: no button', (WidgetTester tester) async {
      await tester.pumpWidget(host(small()));
      expect(find.byType(AppButton), findsNothing);
    });
  });

  group('asserts (ST-04, ST-05, ST-12; ST-13 item 2)', () {
    StateAction act({StateEmphasis e = StateEmphasis.secondary}) =>
        StateAction(label: label, onPressed: () {}, emphasis: e);

    test('small with description fails', () {
      expect(
          () => EmptyState(
              size: StateSize.small,
              vm: const StateVM.empty(title: message, description: 'More.')),
          throwsAssertionError);
    });

    test('small with secondaryAction fails', () {
      expect(
          () => EmptyState(
              size: StateSize.small,
              vm: StateVM.empty(title: message, secondaryAction: act())),
          throwsAssertionError);
    });

    test('small with a primary action fails', () {
      expect(
          () => EmptyState(
              size: StateSize.small,
              vm: StateVM.empty(
                  title: message, action: act(e: StateEmphasis.primary))),
          throwsAssertionError);
    });

    test('small with an icon fails', () {
      expect(
          () => EmptyState(
              size: StateSize.small,
              vm: const StateVM.empty(title: message, icon: Icons.inbox)),
          throwsAssertionError);
    });

    test('regular fails in this slice (ST-02 icon waits for ADR-UI-005)', () {
      expect(() => EmptyState(vm: const StateVM.empty(title: message)),
          throwsAssertionError);
    });

    test('an error view model fails', () {
      expect(
          () => EmptyState(
              size: StateSize.small,
              vm: StateVM.error(title: message, retry: act())),
          throwsAssertionError);
    });

    test('small with message and one secondary action builds', () {
      expect(
          () => EmptyState(
              size: StateSize.small,
              vm: StateVM.empty(title: message, action: act())),
          returnsNormally);
    });
  });

  group('direction and long text (ST-05, CM-07; ST-13 item 10)', () {
    double textRight(WidgetTester tester) {
      final RenderParagraph p =
          tester.renderObject<RenderParagraph>(find.text(message));
      final List<TextBox> boxes = p.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: message.length));
      final double right = boxes
          .map((TextBox b) => b.right)
          .reduce((double a, double b) => a > b ? a : b);
      return p.localToGlobal(Offset(right, 0)).dx;
    }

    double textLeft(WidgetTester tester) {
      final RenderParagraph p =
          tester.renderObject<RenderParagraph>(find.text(message));
      final List<TextBox> boxes = p.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: message.length));
      final double left = boxes
          .map((TextBox b) => b.left)
          .reduce((double a, double b) => a < b ? a : b);
      return p.localToGlobal(Offset(left, 0)).dx;
    }

    testWidgets('RTL: message and button at the right',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(small(onPressed: () {})));
      expect(textRight(tester), moreOrLessEquals(360));
      expect(textLeft(tester), greaterThan(0));
      expect(tester.getTopRight(find.byKey(AppButton.targetKey)).dx, 360);
    });

    testWidgets('LTR: message and button at the left',
        (WidgetTester tester) async {
      await tester.pumpWidget(
          host(small(onPressed: () {}), direction: TextDirection.ltr));
      expect(textLeft(tester), moreOrLessEquals(0));
      expect(textRight(tester), lessThan(360));
      expect(tester.getTopLeft(find.byKey(AppButton.targetKey)).dx, 0);
    });

    testWidgets('long message at 2.0 wraps, block grows, no overflow',
        (WidgetTester tester) async {
      const String long =
          'There is no account yet, so the balance cannot be shown here.';
      await tester.pumpWidget(
          host(small(text: long, onPressed: () {}), scale: 2.0));
      expect(tester.takeException(), isNull);
      final double messageH =
          tester.getSize(find.byKey(EmptyState.messageKey)).height;
      expect(messageH, greaterThan(56));
      expect(messageH % 56, 0);
      expect(blockSize(tester).height, messageH + 12 + 60);
    });
  });

  group('Semantics and interaction (ST-10, ST-11; ST-13 item 9)', () {
    testWidgets('one container node, not a header, no live region',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(small(onPressed: () {})));
      final Semantics node = tester.widget<Semantics>(find
          .descendant(
              of: find.byType(EmptyState),
              matching: find.byWidgetPredicate(
                  (Widget w) => w is Semantics && w.container))
          .first);
      expect(node.properties.header, isNot(true));
      expect(node.properties.liveRegion, isNot(true));
      expect(node.properties.button, isNot(true));
      expect(node.properties.onTap, isNull);
    });

    testWidgets('the block is neither tappable nor focusable itself',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(small(onPressed: () {})));
      expect(ownCount(tester, GestureDetector), 0);
      expect(ownCount(tester, Focus), 0);
      expect(ownCount(tester, FocusableActionDetector), 0);
    });

    testWidgets('the button calls onPressed once per tap',
        (WidgetTester tester) async {
      int calls = 0;
      await tester.pumpWidget(host(small(onPressed: () => calls++)));
      await tester.tap(find.byType(AppButton));
      await tester.pump();
      expect(calls, 1);
      // A tap on the message does nothing.
      await tester.tap(find.text(message));
      await tester.pump();
      expect(calls, 1);
    });
  });
}
