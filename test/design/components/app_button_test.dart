// T-079: AppButton v0 (7-2 variant, geometry and state tables; BU-03,
// BU-05, BU-06, BU-09 items of this slice, BU-10; CM-04, CM-07; MO-01).
// Labels are Latin so widths do not depend on how the test font draws
// Persian (MC-17 applies to lib/ only). Goldens, loading, icons and the
// focus ring are not part of this slice (T-079 non-goals).

import 'package:bluehesab_mini/design/app_motion/app_motion.dart';
import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(
  Widget button, {
  double width = 360,
  double scale = 1.0,
  String theme = 'ivory',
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
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: button,
              ),
            ),
          ),
        ),
      ),
    );

TokenColors colorsOf(String theme) => DesignTokens.colorsByTheme[theme]!;

BoxDecoration decoration(WidgetTester tester) => tester
    .widget<DecoratedBox>(find.descendant(
        of: find.byKey(AppButton.shapeKey),
        matching: find.byType(DecoratedBox)))
    .decoration as BoxDecoration;

int? surfaceOf(WidgetTester tester) => decoration(tester).color?.toARGB32();

int? borderOf(WidgetTester tester) {
  final BoxBorder? b = decoration(tester).border;
  return b == null ? null : (b as Border).top.color.toARGB32();
}

int contentOf(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style!.color!.toARGB32();

/// The button's own Semantics widget: the container under AppButton.
Finder buttonSemantics() => find.descendant(
    of: find.byType(AppButton),
    matching: find.byWidgetPredicate(
        (Widget w) => w is Semantics && w.container && w.excludeSemantics));

Size shapeSize(WidgetTester tester) =>
    tester.getSize(find.byKey(AppButton.shapeKey));

Size targetSize(WidgetTester tester) =>
    tester.getSize(find.byKey(AppButton.targetKey));

void main() {
  group('7-2 variant table (normal state, every theme)', () {
    for (final String theme in DesignTokens.themeIds) {
      testWidgets('$theme: surface, border and content of the five variants',
          (WidgetTester tester) async {
        final TokenColors c = colorsOf(theme);
        final Map<AppButtonVariant, (int?, int?, int)> expected =
            <AppButtonVariant, (int?, int?, int)>{
          AppButtonVariant.primary: (
            c.primary.toARGB32(),
            null,
            c.onFill.toARGB32()
          ),
          AppButtonVariant.secondary: (
            c.surface.toARGB32(),
            c.borderStrong.toARGB32(),
            c.textPrimary.toARGB32()
          ),
          // 7-2 `context.accent` as text = `primary-text` (SE-13).
          AppButtonVariant.tertiary: (null, null, c.primaryText.toARGB32()),
          AppButtonVariant.destructive: (
            c.danger.toARGB32(),
            null,
            c.onFill.toARGB32()
          ),
          AppButtonVariant.destructiveQuiet: (
            null,
            c.danger.toARGB32(),
            c.danger.toARGB32()
          ),
        };
        for (final MapEntry<AppButtonVariant, (int?, int?, int)> e
            in expected.entries) {
          await tester.pumpWidget(host(
              AppButton(label: 'Save', onPressed: () {}, variant: e.key),
              theme: theme));
          expect(surfaceOf(tester), e.value.$1, reason: '${e.key} surface');
          expect(borderOf(tester), e.value.$2, reason: '${e.key} border');
          expect(contentOf(tester, 'Save'), e.value.$3,
              reason: '${e.key} content');
          expect(decoration(tester).borderRadius,
              BorderRadius.circular(DesignTokens.radiusMd));
        }
      });
    }
  });

  group('BU-10 heights and CM-04 touch area (BU-09)', () {
    const Map<AppButtonSize, List<double>> heights =
        <AppButtonSize, List<double>>{
      AppButtonSize.sm: <double>[36, 41, 52],
      AppButtonSize.md: <double>[44, 49, 60],
      AppButtonSize.lg: <double>[48, 49, 60],
    };
    const List<double> scales = <double>[1.0, 1.5, 2.0];
    for (final MapEntry<AppButtonSize, List<double>> e in heights.entries) {
      for (int i = 0; i < scales.length; i++) {
        testWidgets('${e.key.name} at ${scales[i]}: ${e.value[i]} high, '
            'touch area at least 44×44', (WidgetTester tester) async {
          await tester.pumpWidget(host(
              AppButton(label: 'Save', onPressed: () {}, size: e.key),
              scale: scales[i]));
          expect(shapeSize(tester).height, e.value[i]);
          expect(targetSize(tester).height,
              greaterThanOrEqualTo(DesignTokens.touchMin));
          expect(targetSize(tester).width,
              greaterThanOrEqualTo(DesignTokens.touchMin));
          expect(AppButton.minVisualHeight(
                  e.key, DesignTokens.textLabel.line * scales[i]),
              e.value[i]);
        });
      }
    }

    test('between the table points the height is rounded up to whole px', () {
      // s = 1.25: 22 × 1.25 = 27.5 → 28; md 28 + 16 = 44, sm 28 + 8 = 36.
      expect(AppButton.minVisualHeight(AppButtonSize.md, 27.5), 44);
      // s = 1.7: 37.4 → 38; md 54, sm 46, lg 54.
      expect(AppButton.minVisualHeight(AppButtonSize.md, 37.4), 54);
      expect(AppButton.minVisualHeight(AppButtonSize.sm, 37.4), 46);
      expect(AppButton.minVisualHeight(AppButtonSize.lg, 37.4), 54);
    });

    testWidgets('sm: 36 visual inside a 44 touch area, shape centred',
        (WidgetTester tester) async {
      int taps = 0;
      await tester.pumpWidget(host(AppButton(
          label: 'Save', onPressed: () => taps++, size: AppButtonSize.sm)));
      expect(shapeSize(tester).height, DesignTokens.controlSm);
      expect(targetSize(tester).height, DesignTokens.touchMin);
      final Rect target = tester.getRect(find.byKey(AppButton.targetKey));
      final Rect shape = tester.getRect(find.byKey(AppButton.shapeKey));
      expect(shape.center.dy, target.center.dy);
      // A tap in the 4px band outside the shape still counts (CM-04).
      await tester.tapAt(Offset(shape.center.dx, target.top + 1));
      expect(taps, 1);
    });
  });

  group('shared geometry', () {
    testWidgets('horizontal padding space-4 (md, lg) and space-3 (sm)',
        (WidgetTester tester) async {
      for (final AppButtonSize size in AppButtonSize.values) {
        await tester.pumpWidget(
            host(AppButton(label: 'Save', onPressed: () {}, size: size)));
        final double pad = size == AppButtonSize.sm
            ? DesignTokens.space3
            : DesignTokens.space4;
        final Rect shape = tester.getRect(find.byKey(AppButton.shapeKey));
        final Rect text = tester.getRect(find.text('Save'));
        expect(shape.width, text.width + 2 * pad, reason: size.name);
        expect(text.left - shape.left, pad, reason: size.name);
      }
    });

    testWidgets('min width touch-min for a one-letter label',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(AppButton(
          label: 'A', onPressed: () {}, size: AppButtonSize.sm)));
      expect(shapeSize(tester).width, DesignTokens.touchMin);
    });

    testWidgets('expand fills the width', (WidgetTester tester) async {
      await tester.pumpWidget(host(AppButton(
          label: 'Save',
          onPressed: () {},
          size: AppButtonSize.lg,
          expand: true)));
      expect(shapeSize(tester).width, 360);
    });
  });

  group('BU-03, CM-07 label', () {
    testWidgets('a long label wraps to two lines at scale 2.0 and the button '
        'grows; nothing is cut', (WidgetTester tester) async {
      await tester.pumpWidget(host(
          AppButton(label: 'Add a new account', onPressed: () {}),
          scale: 2.0));
      expect(tester.takeException(), isNull);
      final RenderParagraph p =
          tester.renderObject<RenderParagraph>(find.text('Add a new account'));
      expect(p.didExceedMaxLines, isFalse);
      // Two lines of 22 × 2.0.
      expect(tester.getSize(find.text('Add a new account')).height,
          2 * DesignTokens.textLabel.line * 2.0);
      // Two label lines (2 × 22 × 2.0) + 2 × space-2.
      expect(shapeSize(tester).height,
          2 * DesignTokens.textLabel.line * 2.0 + 2 * DesignTokens.space2);
    });
  });

  group('7-2 state table; MO-01', () {
    testWidgets('primary hover (mouse): primary-hover after micro',
        (WidgetTester tester) async {
      final TokenColors c = colorsOf('ivory');
      await tester.pumpWidget(host(AppButton(label: 'Save', onPressed: () {})));
      final TestGesture g =
          await tester.createGesture(kind: PointerDeviceKind.mouse);
      await g.addPointer(location: const Offset(700, 700));
      addTearDown(g.removePointer);
      await tester.pump();
      await g.moveTo(tester.getCenter(find.byKey(AppButton.shapeKey)));
      await tester.pump();
      final Duration micro = MotionToken.micro.duration;
      await tester.pump(micro ~/ 2);
      final int? mid = surfaceOf(tester);
      expect(mid, isNot(c.primary.toARGB32()));
      expect(mid, isNot(c.primaryHover.toARGB32()));
      await tester.pump(micro);
      expect(surfaceOf(tester), c.primaryHover.toARGB32());

      await g.moveTo(const Offset(700, 700));
      await tester.pumpAndSettle();
      expect(surfaceOf(tester), c.primary.toARGB32());
    });

    testWidgets('pressed: primary-pressed and danger-pressed',
        (WidgetTester tester) async {
      final TokenColors c = colorsOf('ivory');
      for (final (AppButtonVariant v, Color base, Color pressed)
          in <(AppButtonVariant, Color, Color)>[
        (AppButtonVariant.primary, c.primary, c.primaryPressed),
        (AppButtonVariant.destructive, c.danger, c.dangerPressed),
      ]) {
        await tester.pumpWidget(
            host(AppButton(label: 'Save', onPressed: () {}, variant: v)));
        final TestGesture g = await tester
            .startGesture(tester.getCenter(find.byKey(AppButton.shapeKey)));
        await tester.pumpAndSettle();
        expect(surfaceOf(tester), pressed.toARGB32(), reason: v.name);
        await g.up();
        await tester.pumpAndSettle();
        expect(surfaceOf(tester), base.toARGB32(), reason: v.name);
      }
    });

    testWidgets('secondary, tertiary, destructiveQuiet: text-primary layer '
        '0.08 on hover, 0.12 when pressed', (WidgetTester tester) async {
      final TokenColors c = colorsOf('ivory');
      int layer(double a, Color? base) {
        final Color l = c.textPrimary.withValues(alpha: a);
        return (base == null ? l : Color.alphaBlend(l, base)).toARGB32();
      }

      for (final (AppButtonVariant v, Color? base)
          in <(AppButtonVariant, Color?)>[
        (AppButtonVariant.secondary, c.surface),
        (AppButtonVariant.tertiary, null),
        (AppButtonVariant.destructiveQuiet, null),
      ]) {
        await tester.pumpWidget(
            host(AppButton(label: 'Save', onPressed: () {}, variant: v)));
        final Offset centre = tester.getCenter(find.byKey(AppButton.shapeKey));
        final TestGesture mouse =
            await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: const Offset(700, 700));
        await tester.pump();
        await mouse.moveTo(centre);
        await tester.pumpAndSettle();
        expect(surfaceOf(tester),
            layer(DesignTokens.stateHoverLayer, base), reason: '${v.name} hover');
        await mouse.down(centre);
        await tester.pumpAndSettle();
        expect(surfaceOf(tester),
            layer(DesignTokens.statePressedLayer, base),
            reason: '${v.name} pressed');
        await mouse.up();
        await mouse.moveTo(const Offset(700, 700));
        await tester.pumpAndSettle();
        await mouse.removePointer();
        expect(surfaceOf(tester), base?.toARGB32(), reason: '${v.name} rest');
      }
    });

    testWidgets('disabled: surface 0.12, content and border 0.38, no call, '
        'no hover', (WidgetTester tester) async {
      final TokenColors c = colorsOf('ivory');
      final int surface = c.textPrimary
          .withValues(alpha: DesignTokens.stateDisabledSurface)
          .toARGB32();
      final int content = c.textPrimary
          .withValues(alpha: DesignTokens.stateDisabledContent)
          .toARGB32();
      for (final AppButtonVariant v in AppButtonVariant.values) {
        await tester.pumpWidget(
            host(AppButton(label: 'Save', onPressed: null, variant: v)));
        expect(surfaceOf(tester), surface, reason: v.name);
        expect(contentOf(tester, 'Save'), content, reason: v.name);
        final bool bordered = v == AppButtonVariant.secondary ||
            v == AppButtonVariant.destructiveQuiet;
        expect(borderOf(tester), bordered ? content : null, reason: v.name);
      }
      final TestGesture mouse =
          await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(700, 700));
      addTearDown(mouse.removePointer);
      await tester.pump();
      await mouse.moveTo(tester.getCenter(find.byKey(AppButton.shapeKey)));
      await tester.pumpAndSettle();
      expect(surfaceOf(tester), surface);
    });
  });

  group('activation and Semantics (BU-05, BU-09)', () {
    testWidgets('tap, Enter and Space call onPressed once each',
        (WidgetTester tester) async {
      int taps = 0;
      await tester
          .pumpWidget(host(AppButton(label: 'Save', onPressed: () => taps++)));
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      expect(taps, 1);
      Focus.of(tester.element(find.byKey(AppButton.targetKey))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(taps, 3);
    });

    testWidgets('disabled: no call on tap, not focusable',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(const AppButton(label: 'Save', onPressed: null)));
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pumpAndSettle();
      final FocusNode node =
          Focus.of(tester.element(find.byKey(AppButton.targetKey)));
      expect(node.canRequestFocus, isFalse);
    });

    testWidgets('Semantics: button with the visible label; enabled state',
        (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      await tester.pumpWidget(host(AppButton(label: 'Save', onPressed: () {})));
      Semantics node() => tester.widget<Semantics>(buttonSemantics());
      expect(tester.getSemantics(buttonSemantics()).label, 'Save');
      expect(node().properties.button, isTrue);
      expect(node().properties.enabled, isTrue);
      expect(node().properties.onTap, isNotNull);
      await tester.pumpWidget(host(const AppButton(label: 'Save', onPressed: null)));
      expect(tester.getSemantics(buttonSemantics()).label, 'Save');
      expect(node().properties.button, isTrue);
      expect(node().properties.enabled, isFalse);
      expect(node().properties.onTap, isNull);
      h.dispose();
    });
  });

  group('BU-06 disabledReason', () {
    testWidgets('primary lg disabled: caption line in text-secondary above '
        'the button, repeated as Semantics hint', (WidgetTester tester) async {
      final SemanticsHandle h = tester.ensureSemantics();
      final TokenColors c = colorsOf('ivory');
      await tester.pumpWidget(host(const AppButton(
        label: 'Save',
        onPressed: null,
        size: AppButtonSize.lg,
        expand: true,
        disabledReason: 'Pick an account first',
      )));
      final Finder reason = find.byKey(AppButton.reasonKey);
      expect(reason, findsOneWidget);
      final Text t = tester.widget<Text>(reason);
      expect(t.style!.fontSize, DesignTokens.textCaption.size);
      expect(t.style!.color!.toARGB32(), c.textSecondary.toARGB32());
      expect(t.maxLines, 1);
      expect(tester.getRect(reason).bottom,
          lessThanOrEqualTo(tester.getRect(find.byKey(AppButton.targetKey)).top));
      expect(tester.getSemantics(buttonSemantics()).label, 'Save');
      expect(tester.getSemantics(buttonSemantics()).hint,
          'Pick an account first');
      h.dispose();
    });

    testWidgets('enabled: no reason line', (WidgetTester tester) async {
      await tester.pumpWidget(host(AppButton(
        label: 'Save',
        onPressed: () {},
        size: AppButtonSize.lg,
        disabledReason: 'Pick an account first',
      )));
      expect(find.byKey(AppButton.reasonKey), findsNothing);
    });

    test('only primary lg may have a reason (assert)', () {
      expect(
          () => AppButton(
              label: 'Save',
              onPressed: null,
              size: AppButtonSize.md,
              disabledReason: 'x'),
          throwsAssertionError);
      expect(
          () => AppButton(
              label: 'Save',
              onPressed: null,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.lg,
              disabledReason: 'x'),
          throwsAssertionError);
    });
  });
}
