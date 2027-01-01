// T-110: AppBottomNav (BN-01, BN-03, BN-04, BN-05, BN-06; ND-03; ESC-022
// interim surface and height). Texts are Latin so widths do not depend on
// how the test font draws Persian (MC-17 applies to lib/ only).

import 'package:bluehesab_mini/design/components/app_bottom_nav.dart';
import 'package:bluehesab_mini/design/icons/app_icon.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const String navLabel = 'Main navigation';

AppBottomNavItem item(int i, BottomNavAccent accent, AppIconId icon) =>
    AppBottomNavItem(
      icon: icon,
      label: 'S$i',
      semanticLabel: 'Full $i',
      positionLabel: '${i + 1} of 5',
      accent: accent,
    );

final List<AppBottomNavItem> five = <AppBottomNavItem>[
  item(0, BottomNavAccent.primary, AppIconId.navHome),
  item(1, BottomNavAccent.primary, AppIconId.navAccounting),
  item(2, BottomNavAccent.tasks, AppIconId.navTasks),
  item(3, BottomNavAccent.health, AppIconId.navHealth),
  item(4, BottomNavAccent.car, AppIconId.navCar),
];

Widget host(
  AppBottomNav bar, {
  double width = 360,
  double scale = 1.0,
  String theme = 'ivory',
  TextDirection dir = TextDirection.rtl,
  double insetBottom = 0,
}) =>
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(scale),
        viewPadding: EdgeInsets.only(bottom: insetBottom),
        padding: EdgeInsets.only(bottom: insetBottom),
      ),
      child: Theme(
        data: ThemeData(extensions: <ThemeExtension<dynamic>>[
          AppColors(DesignTokens.colorsByTheme[theme]!),
        ]),
        child: Directionality(
          textDirection: dir,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: SizedBox(width: width, child: bar),
          ),
        ),
      ),
    );

AppBottomNav bar({
  List<AppBottomNavItem>? items,
  int? selected = 0,
  ValueChanged<int>? onSelect,
}) =>
    AppBottomNav(
      items: items ?? five,
      selectedIndex: selected,
      semanticLabel: navLabel,
      onSelect: onSelect ?? (_) {},
    );

BoxDecoration? pillDecoration(WidgetTester tester, int i) {
  final Container c = tester.widget<Container>(find.byKey(AppBottomNav.pillKey(i)));
  return c.decoration as BoxDecoration?;
}

void main() {
  group('BN-01, BN-03 order and equal widths', () {
    for (final TextDirection dir in TextDirection.values) {
      testWidgets('five slots start to end, $dir', (WidgetTester tester) async {
        await tester.pumpWidget(host(bar(), dir: dir));
        final List<Rect> cells = <Rect>[
          for (int i = 0; i < 5; i++)
            tester.getRect(find.byKey(AppBottomNav.cellKey(i))),
        ];
        for (final Rect r in cells) {
          expect(r.width, closeTo(72, 0.01));
        }
        if (dir == TextDirection.rtl) {
          expect(cells.first.right, closeTo(360, 0.01));
          expect(cells.last.left, closeTo(0, 0.01));
          for (int i = 1; i < 5; i++) {
            expect(cells[i].right, closeTo(cells[i - 1].left, 0.01));
          }
        } else {
          expect(cells.first.left, closeTo(0, 0.01));
          expect(cells.last.right, closeTo(360, 0.01));
          for (int i = 1; i < 5; i++) {
            expect(cells[i].left, closeTo(cells[i - 1].right, 0.01));
          }
        }
      });
    }

    testWidgets('four slots in the minimum case (IN-5)',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(bar(items: five.sublist(0, 4))));
      for (int i = 0; i < 4; i++) {
        expect(tester.getSize(find.byKey(AppBottomNav.cellKey(i))).width,
            closeTo(90, 0.01));
      }
      expect(find.byKey(AppBottomNav.cellKey(4)), findsNothing);
    });

    testWidgets('full width of the bar', (WidgetTester tester) async {
      await tester.pumpWidget(host(bar(), width: 420));
      expect(tester.getSize(find.byKey(AppBottomNav.barKey)).width, 420);
    });
  });

  group('BN-03 height (ESC-022 interim at 2.0)', () {
    for (final double scale in <double>[1.0, 1.5]) {
      testWidgets('bottom-nav-height + safe area at scale $scale',
          (WidgetTester tester) async {
        await tester.pumpWidget(host(bar(), scale: scale, insetBottom: 20));
        expect(tester.getSize(find.byKey(AppBottomNav.barKey)).height,
            DesignTokens.bottomNavHeight + 20);
      });
    }

    testWidgets('scale 2.0 grows instead of clipping the label',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(bar(), scale: 2.0, insetBottom: 20));
      expect(tester.takeException(), isNull);
      final Rect barRect = tester.getRect(find.byKey(AppBottomNav.barKey));
      expect(barRect.height,
          greaterThanOrEqualTo(DesignTokens.bottomNavHeight + 20));
      for (int i = 0; i < 5; i++) {
        final Rect label = tester.getRect(find.text('S$i'));
        expect(label.top, greaterThanOrEqualTo(barRect.top));
        expect(label.bottom, lessThanOrEqualTo(barRect.bottom - 20 + 0.01));
      }
    });

    testWidgets('no safe area: exactly bottom-nav-height',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(bar()));
      expect(tester.getSize(find.byKey(AppBottomNav.barKey)).height,
          DesignTokens.bottomNavHeight);
    });
  });

  group('BN-03 touch target', () {
    testWidgets('the whole cell taps, at least touch-min high',
        (WidgetTester tester) async {
      final List<int> taps = <int>[];
      await tester.pumpWidget(host(bar(onSelect: taps.add)));
      for (int i = 0; i < 5; i++) {
        final Rect r = tester.getRect(find.byKey(AppBottomNav.cellKey(i)));
        expect(r.height, greaterThanOrEqualTo(DesignTokens.touchMin));
        // Near a corner of the cell, far from the pill and the label.
        await tester.tapAt(r.topLeft + const Offset(2, 2));
      }
      expect(taps, <int>[0, 1, 2, 3, 4]);
    });
  });

  group('BN-04 states', () {
    for (final String theme in DesignTokens.colorsByTheme.keys) {
      testWidgets('active pill and label colours, $theme',
          (WidgetTester tester) async {
        final TokenColors c = DesignTokens.colorsByTheme[theme]!;
        final Map<int, Color> subtle = <int, Color>{
          0: c.primarySubtle,
          2: c.accentTasksSubtle,
          3: c.accentHealthSubtle,
          4: c.accentCarSubtle,
        };
        for (final int active in subtle.keys) {
          await tester.pumpWidget(host(bar(selected: active), theme: theme));
          for (int i = 0; i < 5; i++) {
            final BoxDecoration? d = pillDecoration(tester, i);
            final Text label = tester.widget<Text>(find.text('S$i'));
            if (i == active) {
              expect(d, isNotNull);
              expect(d!.color, subtle[active]);
              expect(d.borderRadius,
                  BorderRadius.circular(DesignTokens.radiusFull));
              expect(label.style!.color, c.textPrimary);
            } else {
              expect(d, isNull);
              expect(label.style!.color, c.textSecondary);
            }
          }
        }
      });
    }

    testWidgets('pill size and icon', (WidgetTester tester) async {
      await tester.pumpWidget(host(bar()));
      for (int i = 0; i < 5; i++) {
        expect(tester.getSize(find.byKey(AppBottomNav.pillKey(i))),
            const Size(DesignTokens.iconLg + 2 * DesignTokens.space4,
                DesignTokens.iconLg + 2 * DesignTokens.space1));
      }
      final List<AppIcon> icons =
          tester.widgetList<AppIcon>(find.byType(AppIcon)).toList();
      expect(icons.map((AppIcon a) => a.id).toList(),
          five.map((AppBottomNavItem x) => x.icon).toList());
      for (final AppIcon a in icons) {
        expect(a.size, AppIconSize.lg);
        expect(a.decorative, isTrue);
      }
    });

    testWidgets('one label weight, one line, never ellipsized (ND-03)',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(bar(selected: 1)));
      final Set<FontWeight?> weights = <FontWeight?>{};
      for (int i = 0; i < 5; i++) {
        final Text t = tester.widget<Text>(find.text('S$i'));
        weights.add(t.style!.fontWeight);
        expect(t.maxLines, 1);
        expect(t.softWrap, isFalse);
        expect(t.overflow, isNot(TextOverflow.ellipsis));
        expect(
            tester.renderObject<RenderParagraph>(find.text('S$i')).didExceedMaxLines,
            isFalse);
      }
      expect(weights.length, 1);
    });

    testWidgets('no slot selected', (WidgetTester tester) async {
      await tester.pumpWidget(host(bar(selected: null)));
      for (int i = 0; i < 5; i++) {
        expect(pillDecoration(tester, i), isNull);
      }
    });

    testWidgets('interim surface: surface with a top border, no shadow',
        (WidgetTester tester) async {
      await tester.pumpWidget(host(bar()));
      final DecoratedBox box =
          tester.widget<DecoratedBox>(find.byKey(AppBottomNav.barKey));
      final BoxDecoration d = box.decoration as BoxDecoration;
      final TokenColors c = DesignTokens.colorsByTheme['ivory']!;
      expect(d.color, c.surface);
      expect(d.boxShadow, isNull);
      final Border b = d.border! as Border;
      expect(b.top.color, c.border);
      expect(b.top.width, 1);
      expect(b.bottom, BorderSide.none);
    });
  });

  group('BN-06 semantics', () {
    testWidgets('bar label, item title, selected and position',
        (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(host(bar(selected: 2)));
      expect(find.bySemanticsLabel(navLabel), findsOneWidget);
      for (int i = 0; i < 5; i++) {
        final Finder cell = find.byKey(AppBottomNav.cellKey(i));
        final SemanticsNode node = tester.getSemantics(cell);
        expect(node.label, 'Full $i');
        expect(node.hint, '${i + 1} of 5');
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        final Semantics props = tester.widget<Semantics>(find
            .ancestor(of: cell, matching: find.byType(Semantics))
            .first);
        expect(props.properties.button, isTrue);
        expect(props.properties.selected, i == 2);
      }
      // The short label and the icon are not separate nodes.
      expect(find.bySemanticsLabel('S0'), findsNothing);
      handle.dispose();
    });
  });

  group('BN-01 assertions', () {
    test('fewer than four or more than five slots', () {
      expect(() => bar(items: five.sublist(0, 3)), throwsAssertionError);
      expect(
          () => bar(items: <AppBottomNavItem>[...five, five.first]),
          throwsAssertionError);
    });

    test('selected index out of range', () {
      expect(() => bar(selected: 5), throwsAssertionError);
      expect(() => bar(selected: -1), throwsAssertionError);
    });
  });
}
