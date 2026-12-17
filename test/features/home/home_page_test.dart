// T-077: Home page v0 — header and HM-06 grid (HM-01, HM-03, HM-06; PG-02,
// PH-02, SB-01, 7-16-08). Texts and amounts are Latin so widths do not
// depend on how the test font draws Persian (MC-17 applies to lib/ only).

import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/components/label_joins.dart';
import 'package:bluehesab_mini/design/components/page_header.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/layout/window_class.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/features/home/home_page.dart';
import 'package:bluehesab_mini/features/home/home_vm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _list({required String previous, required String next}) =>
    '$previous | $next';
String _labelled({required String title, required String value}) =>
    '$title = $value';
const LabelJoins joins = LabelJoins(list: _list, labelled: _labelled);

MoneyVM latin(String number) =>
    MoneyVM(numberText: number, unitText: 'IRR', spokenText: number);

final BalanceCardVM balance = BalanceCardVM(
  label: 'Total',
  hero: HeroValue.money(
      minor: BigInt.from(1250000), format: (BigInt _) => latin('125')),
  rows: <SummaryRowVM>[
    SummaryRowVM.money(label: 'In', money: latin('20')),
    SummaryRowVM.money(label: 'Out', money: latin('8')),
  ],
);

const String title = 'Today';
const String date = 'Saturday 2 Aban';

/// Pumps [child] in a [width] × [height] window with the Ivory colours.
Future<void> pumpWindow(WidgetTester tester, Widget child,
    {double width = 360,
    double height = 800,
    TextDirection dir = TextDirection.rtl}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MediaQuery(
    data: MediaQueryData(size: Size(width, height)),
    child: Theme(
      data: ThemeData(extensions: <ThemeExtension<dynamic>>[
        const AppColors(DesignTokens.colorsIvory),
      ]),
      child: Directionality(textDirection: dir, child: child),
    ),
  ));
}

HomePage page({String? dateText, bool withBalance = true, bool open = false}) =>
    HomePage(
      vm: HomeVM(
          title: title,
          dateText: dateText,
          balance: withBalance ? balance : null),
      joins: joins,
      sidebarOpen: open,
    );

void main() {
  group('columns (HM-06, SB-01)', () {
    test('per window class; Expanded follows the sidebar', () {
      expect(homeColumns(WindowClass.compact), 1);
      expect(homeColumns(WindowClass.medium), 2);
      expect(homeColumns(WindowClass.expanded), 3);
      expect(homeColumns(WindowClass.expanded, sidebarOpen: true), 2);
      expect(homeColumns(WindowClass.large), 3);
      expect(homeColumns(WindowClass.large, sidebarOpen: true), 3);
    });

    // width → (grid start x from the left in LTR terms, grid width, cell).
    final Map<double, (double, double, double)> expected =
        <double, (double, double, double)>{
      360: (16, 328, 328), // Compact: 1 column, padding 16
      700: (24, 652, (652 - 16) / 2), // Medium: 2 columns, gap 16
      1000: (32, 936, (936 - 2 * 24) / 3), // Expanded: 3 columns, gap 24
      1400: (140, 1120, (1120 - 2 * 24) / 3), // Large: content-max, centred
      1600: (240, 1120, (1120 - 2 * 24) / 3),
    };
    for (final MapEntry<double, (double, double, double)> e
        in expected.entries) {
      testWidgets('width ${e.key}: grid and balance cell', (tester) async {
        await pumpWindow(tester, page(), width: e.key);
        final Rect grid = tester.getRect(find.byKey(HomePage.gridKey));
        expect(grid.left, e.value.$1);
        expect(grid.width, e.value.$2);
        final Rect card = tester.getRect(find.byKey(HomePage.balanceKey));
        expect(card.width, closeTo(e.value.$3, 1e-9));
        // RTL: the first cell is at the start (right) edge of the grid.
        expect(card.right, grid.right);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Expanded with the sidebar open: 2 columns', (tester) async {
      await pumpWindow(tester, page(open: true), width: 1000);
      expect(tester.getSize(find.byKey(HomePage.balanceKey)).width,
          (936 - 24) / 2);
    });
  });

  group('spacing (PH-02, 7-16-08)', () {
    testWidgets('Compact: first card space-4 under the 64 bar',
        (tester) async {
      await pumpWindow(tester, page());
      expect(tester.getRect(find.byKey(PageHeader.barKey)).bottom,
          DesignTokens.topbarHeight);
      expect(tester.getRect(find.byKey(HomePage.balanceKey)).top,
          DesignTokens.topbarHeight + DesignTokens.space4);
    });

    testWidgets('Expanded without a date: no header row, card at space-4',
        (tester) async {
      await pumpWindow(tester, page(), width: 1000);
      expect(find.byKey(PageHeader.rowKey), findsNothing);
      expect(find.text(title), findsNothing); // TopBar draws it (PG-02)
      expect(tester.getRect(find.byKey(HomePage.balanceKey)).top,
          DesignTokens.space4);
    });
  });

  group('header (HM-01, PH-02)', () {
    testWidgets('title and date from the VM', (tester) async {
      await pumpWindow(tester, page(dateText: date));
      expect(find.text(title), findsOneWidget);
      expect(find.text(date), findsOneWidget);
    });

    testWidgets('Compact: the bar stays while the content scrolls',
        (tester) async {
      await pumpWindow(tester, page(), height: 200);
      final double cardTop =
          tester.getRect(find.byKey(HomePage.balanceKey)).top;
      await tester.drag(
          find.byKey(HomePage.balanceKey), const Offset(0, -60));
      await tester.pump();
      expect(tester.getRect(find.byKey(PageHeader.barKey)).top, 0);
      expect(tester.getRect(find.byKey(HomePage.balanceKey)).top,
          lessThan(cardTop));
    });

    testWidgets('Expanded: the date row scrolls with the content',
        (tester) async {
      await pumpWindow(tester, page(dateText: date), width: 1000, height: 200);
      final double rowTop = tester.getRect(find.byKey(PageHeader.rowKey)).top;
      await tester.drag(
          find.byKey(HomePage.balanceKey), const Offset(0, -60));
      await tester.pump();
      expect(tester.getRect(find.byKey(PageHeader.rowKey)).top,
          lessThan(rowTop));
    });
  });

  group('balance card (HM-03)', () {
    testWidgets('a homeBalance SummaryCard in the first cell',
        (tester) async {
      await pumpWindow(tester, page());
      final SummaryCard card =
          tester.widget<SummaryCard>(find.byKey(HomePage.balanceKey));
      expect(card.placement, SummaryPlacement.homeBalance);
      expect(card.label, 'Total');
      expect(card.rows, hasLength(2));
    });

    testWidgets('no balance in the VM: no card', (tester) async {
      await pumpWindow(tester, page(withBalance: false));
      expect(find.byType(SummaryCard), findsNothing);
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('HomeGrid order (HM-06: reading order, no masonry)', () {
    Widget box(int i, double h) =>
        SizedBox(key: ValueKey<int>(i), height: h);

    Widget grid(int columns) => Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            child: HomeGrid(
              columns: columns,
              gap: 20,
              children: <Widget>[box(0, 100), box(1, 50), box(2, 70)],
            ),
          ),
        );

    Rect at(WidgetTester tester, int i) =>
        tester.getRect(find.byKey(ValueKey<int>(i)));

    for (final TextDirection dir in TextDirection.values) {
      testWidgets('3 columns, $dir', (tester) async {
        await pumpWindow(tester, grid(3), dir: dir);
        final bool rtl = dir == TextDirection.rtl;
        expect(at(tester, 0).width, closeTo((300 - 40) / 3, 1e-9));
        if (rtl) {
          expect(at(tester, 0).right, 300);
          expect(at(tester, 0).left, greaterThan(at(tester, 1).left));
          expect(at(tester, 1).left, greaterThan(at(tester, 2).left));
        } else {
          expect(at(tester, 0).left, 0);
          expect(at(tester, 0).left, lessThan(at(tester, 1).left));
          expect(at(tester, 1).left, lessThan(at(tester, 2).left));
        }
      });

      testWidgets('2 columns, $dir: rows aligned to the top', (tester) async {
        await pumpWindow(tester, grid(2), dir: dir);
        expect(at(tester, 0).top, 0);
        expect(at(tester, 1).top, 0); // shorter card is not pulled down
        // The third card starts a new row under the taller card + gap.
        expect(at(tester, 2).top, 100 + 20);
        final bool rtl = dir == TextDirection.rtl;
        expect(rtl ? at(tester, 2).right : at(tester, 2).left,
            rtl ? 300 : 0);
      });
    }
  });

  // T-083 (HM-03, HMX-04; 7-5 states table): no active account.
  group('balance card without accounts (HM-03, HMX-04)', () {
    HomePage emptyPage({VoidCallback? onCreate}) => HomePage(
          vm: HomeVM(
            title: title,
            balanceEmpty: StateVM.empty(
              title: 'Create your first account.',
              action: onCreate == null
                  ? null
                  : StateAction(label: 'Create', onPressed: onCreate),
            ),
          ),
          joins: joins,
        );

    testWidgets('EmptyState small inside the balance card, no number',
        (tester) async {
      await pumpWindow(tester, emptyPage());
      final Finder card = find.byKey(HomePage.balanceKey);
      expect(card, findsOneWidget);
      expect(
          find.descendant(of: card, matching: find.byType(EmptyState)),
          findsOneWidget);
      expect(find.text('Create your first account.'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('summary-hero-number')),
          findsNothing);
      expect(find.byType(AppButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with an action, the button calls it', (tester) async {
      int taps = 0;
      await pumpWindow(tester, emptyPage(onCreate: () => taps++));
      expect(find.byType(AppButton), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      expect(taps, 1);
    });

    test('ready and empty together assert', () {
      expect(
          () => HomeVM(
                title: title,
                balance: balance,
                balanceEmpty: const StateVM.empty(title: 'x'),
              ),
          throwsAssertionError);
    });
  });
}
