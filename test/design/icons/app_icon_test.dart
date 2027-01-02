// T-109: icon registry and AppIcon (2-7, RT-03, AD-06, ADRX-05, RKX-07;
// T-112: `nav-more`, BN-04, SE-25;
// ADR-UI-005 interim: logical names only, no glyph).

import 'package:bluehesab_mini/app/navigation/destination_catalog.dart';
import 'package:bluehesab_mini/design/icons/app_icon.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The 2-7 directional names (mirrored in RTL).
const List<String> directionalNames = <String>[
  'arrow',
  'chevron',
  'back',
  'forward',
  'send',
  'undo',
  'redo',
];

/// The 2-7 semantic names (never mirrored).
const List<String> semanticNames = <String>[
  'clock',
  'chart',
  'check',
  'plus',
  'close',
  'search',
  'camera',
  'mic',
];

/// Table 7-16-4-A tone icons.
const List<String> toneNames = <String>['check', 'warning', 'error', 'info'];

Widget host(Widget child, {TextDirection direction = TextDirection.rtl}) {
  return Directionality(
    textDirection: direction,
    child: Center(child: child),
  );
}

void main() {
  group('registry (RKX-07, ADRX-05)', () {
    test('every destination iconId resolves', () {
      for (final DestinationId id in DestinationId.values) {
        final String name = destinationOf(id).iconId;
        final AppIconId? entry = AppIconId.byName(name);
        expect(entry, isNotNull, reason: name);
        expect(entry!.logicalName, name);
      }
    });

    test('holds every 2-7 name and every tone icon', () {
      for (final String name in <String>[
        ...directionalNames,
        ...semanticNames,
        ...toneNames,
      ]) {
        expect(AppIconId.byName(name), isNotNull, reason: name);
      }
    });

    test('holds nothing outside the ADRX-05 list', () {
      final Set<String> expected = <String>{
        ...directionalNames,
        ...semanticNames,
        ...toneNames,
        for (final DestinationId id in DestinationId.values)
          destinationOf(id).iconId,
        'nav-more',
      };
      expect(
        AppIconId.values.map((AppIconId i) => i.logicalName).toSet(),
        expected,
      );
    });

    test('logical names are unique', () {
      final List<String> names =
          AppIconId.values.map((AppIconId i) => i.logicalName).toList();
      expect(names.toSet().length, names.length);
    });

    test('nav-more is the «بیشتر» slot and is not mirrored (BN-04, SE-25)',
        () {
      expect(AppIconId.byName('nav-more'), AppIconId.navMore);
      expect(AppIconId.navMore.mirrorsInRtl, isFalse);
    });

    test('unknown name gives null', () {
      expect(AppIconId.byName('nav-unknown'), isNull);
      expect(AppIconId.byName(''), isNull);
    });

    test('only the 2-7 directional icons mirror (RT-03)', () {
      for (final AppIconId id in AppIconId.values) {
        expect(
          id.mirrorsInRtl,
          directionalNames.contains(id.logicalName),
          reason: id.logicalName,
        );
      }
    });
  });

  group('AppIcon', () {
    testWidgets('lays out at the token sizes and draws no glyph',
        (WidgetTester tester) async {
      final Map<AppIconSize, double> sizes = <AppIconSize, double>{
        AppIconSize.sm: DesignTokens.iconSm,
        AppIconSize.md: DesignTokens.iconMd,
        AppIconSize.lg: DesignTokens.iconLg,
      };
      for (final MapEntry<AppIconSize, double> e in sizes.entries) {
        await tester.pumpWidget(host(
            AppIcon(AppIconId.navHome, size: e.key, decorative: true)));
        expect(tester.getSize(find.byType(AppIcon)), Size.square(e.value));
        expect(
            find.descendant(
                of: find.byType(AppIcon), matching: find.byType(Text)),
            findsNothing);
        expect(
            find.descendant(
                of: find.byType(AppIcon), matching: find.byType(Icon)),
            findsNothing);
      }
    });

    testWidgets('default size is icon-lg', (WidgetTester tester) async {
      await tester.pumpWidget(
          host(const AppIcon(AppIconId.plus, decorative: true)));
      expect(tester.getSize(find.byType(AppIcon)),
          const Size.square(DesignTokens.iconLg));
    });

    Finder flipUnder() => find.descendant(
          of: find.byType(AppIcon),
          matching: find.byType(Transform),
        );

    testWidgets('directional icon flips under RTL only (2-7, RT-03)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
          host(const AppIcon(AppIconId.chevron, decorative: true)));
      expect(flipUnder(), findsOneWidget);
      final Transform t = tester.widget<Transform>(flipUnder());
      expect(t.transform.getRow(0).x, -1);

      await tester.pumpWidget(host(
          const AppIcon(AppIconId.chevron, decorative: true),
          direction: TextDirection.ltr));
      expect(flipUnder(), findsNothing);
    });

    testWidgets('semantic icon never flips (2-7)', (WidgetTester tester) async {
      for (final TextDirection d in TextDirection.values) {
        for (final AppIconId id in <AppIconId>[
          AppIconId.clock,
          AppIconId.check,
          AppIconId.navTasks,
        ]) {
          await tester
              .pumpWidget(host(AppIcon(id, decorative: true), direction: d));
          expect(flipUnder(), findsNothing, reason: '$id $d');
        }
      }
    });

    testWidgets('labelled icon exposes its label (2-7)',
        (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(
          host(const AppIcon(AppIconId.search, semanticLabel: 'search label')));
      expect(find.bySemanticsLabel('search label'), findsOneWidget);
      final Semantics s = tester.widget<Semantics>(find.descendant(
          of: find.byType(AppIcon), matching: find.byType(Semantics)));
      expect(s.properties.label, 'search label');
      expect(s.properties.image, isTrue);
      handle.dispose();
    });

    testWidgets('decorative icon is excluded from semantics (2-7)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
          host(const AppIcon(AppIconId.search, decorative: true)));
      expect(
          find.descendant(
              of: find.byType(AppIcon), matching: find.byType(ExcludeSemantics)),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(AppIcon), matching: find.byType(Semantics)),
          findsNothing);
    });

    test('needs exactly one of label or decorative (2-7)', () {
      AppIcon make({String? label, bool decorative = false}) =>
          AppIcon(AppIconId.plus, semanticLabel: label, decorative: decorative);
      expect(() => make(), throwsAssertionError);
      expect(() => make(label: 'x', decorative: true), throwsAssertionError);
      expect(make(label: 'x').semanticLabel, 'x');
      expect(make(decorative: true).decorative, isTrue);
    });
  });
}
