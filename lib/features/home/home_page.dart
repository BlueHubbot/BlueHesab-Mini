// T-077: Home page v0 — PageHeader and the HM-06 grid (HM-01, HM-03, HM-06;
// PG-01, PG-02, PH-02, SB-01, 7-16-08).
//
// - Structure (HM-01, PG-01): PageHeader, then the cards. DayRing (HM-02)
//   is not built: no module with an arc exists in v0.1 (DM-01). Module
//   widgets (HM-04) arrive with their packets.
// - Columns (HM-06): Compact 1, Medium 2, Expanded 3 with the sidebar
//   collapsed (SB-01 default for Expanded) and 2 with it open, Large 3 with
//   the card area at most `content-max` wide and centred (D0: `content-max`
//   is the card area inside the page padding). Rows in reading order,
//   aligned to the top: no masonry.
// - Spacing only from tokens (TK-13): page padding and card gap of the
//   window class (table 2-5), `space-4` between the header and the first
//   card (PH-02, 7-16-08).
// - The header is fixed in Compact and Medium and only the content scrolls
//   (PH-02); in Expanded and Large it scrolls with the content (7-16-08).

import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/components/label_joins.dart';
import 'package:bluehesab_mini/design/components/page_header.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/layout/window_class.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

import 'home_vm.dart';

/// HM-06 column count for [window]; [sidebarOpen] matters only in Expanded.
int homeColumns(WindowClass window, {bool sidebarOpen = false}) =>
    switch (window) {
      WindowClass.compact => 1,
      WindowClass.medium => 2,
      WindowClass.expanded => sidebarOpen ? 2 : 3,
      WindowClass.large => 3,
    };

/// The Home page (HM-01).
class HomePage extends StatelessWidget {
  /// Creates the page for [vm]; [joins] are the SC-09 label joins from the
  /// composition root (KN-06).
  const HomePage({
    super.key,
    required this.vm,
    required this.joins,
    this.sidebarOpen = false,
  });

  /// What the page shows.
  final HomeVM vm;

  /// SC-09 label joins (FMX-10, FMX-11).
  final LabelJoins joins;

  /// Sidebar state (SB-01); the sidebar does not exist yet, so the default
  /// for Expanded (collapsed) applies.
  final bool sidebarOpen;

  /// Key of the page root (tests).
  static const Key pageKey = Key('home-page');

  /// Key of the card area (tests).
  static const Key gridKey = Key('home-grid');

  /// Key of the balance card (tests).
  static const Key balanceKey = Key('home-balance');

  List<Widget> _cards() {
    final BalanceCardVM? b = vm.balance;
    final StateVM? empty = vm.balanceEmpty;
    return <Widget>[
      // T-083 (HM-03, HMX-04): no active account → EmptyState small in the
      // balance card frame (7-5 states table).
      if (empty != null)
        SummaryCard.heroState(
          key: balanceKey,
          placement: SummaryPlacement.homeBalance,
          state: CardState.empty,
          stateContent: empty,
        )
      else if (b != null)
        SummaryCard.hero(
          key: balanceKey,
          placement: SummaryPlacement.homeBalance,
          label: b.label,
          hero: b.hero,
          rows: b.rows,
          finePrint: b.finePrint,
          joins: joins,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final WindowClass window = WindowClass.of(context);
    final double pad = window.layout.pagePadding;
    final PageHeader header = PageHeader(
      vm: PageHeaderVM(title: vm.title, subtitle: vm.dateText),
    );
    final Widget content = Padding(
      padding: EdgeInsetsDirectional.only(
        start: pad,
        end: pad,
        top: DesignTokens.space4,
        bottom: pad,
      ),
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: window == WindowClass.large
                ? DesignTokens.contentMax
                : double.infinity,
          ),
          child: HomeGrid(
            key: gridKey,
            columns: homeColumns(window, sidebarOpen: sidebarOpen),
            gap: window.layout.cardGap,
            children: _cards(),
          ),
        ),
      ),
    );

    return ColoredBox(
      key: pageKey,
      color: context.colors.background,
      child: window.hasTopBar
          ? SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[header, content],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                header,
                Expanded(child: SingleChildScrollView(child: content)),
              ],
            ),
    );
  }
}

/// Equal-width columns filled row by row in reading order, each row aligned
/// to the top (HM-06: no masonry, predictable reading and Tab order).
class HomeGrid extends StatelessWidget {
  /// Creates a grid of [columns] columns with [gap] between cells.
  const HomeGrid({
    super.key,
    required this.columns,
    required this.gap,
    required this.children,
  }) : assert(columns > 0, 'at least one column');

  /// Number of columns.
  final int columns;

  /// Horizontal and vertical gap between cells.
  final double gap;

  /// The cards, in reading order.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double cell =
              (constraints.maxWidth - gap * (columns - 1)) / columns;
          final List<Widget> rows = <Widget>[];
          for (int start = 0; start < children.length; start += columns) {
            final int end = (start + columns < children.length)
                ? start + columns
                : children.length;
            if (rows.isNotEmpty) {
              rows.add(SizedBox(height: gap));
            }
            rows.add(Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = start; i < end; i++) ...<Widget>[
                  if (i > start) SizedBox(width: gap),
                  SizedBox(width: cell, child: children[i]),
                ],
              ],
            ));
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rows,
          );
        },
      );
}
