// T-110: the bottom bar, a base component (section 5-2; BN-01, BN-03,
// BN-04, BN-05, BN-06; ND-03).
//
// The bar draws the items its caller prepared: it knows nothing about
// modules, pins or the destination catalog (the shell builds the items from
// `bottomBarSlots`, `NavPins` and the typed titles). Every text arrives ready
// from the catalog through props (KN-06, CM-10); icons only through
// `AppIcon` (AD-06).
//
// Interim defaults while ESC-022 is open (AG-16):
// - surface: `surface` with a 1px top `border`, no shadow or radius (panel
//   row of table 2-4, TK-10, TK-11);
// - height: at least `bottom-nav-height` + bottom view padding, and it grows
//   with the label line instead of clipping it (text scale 2.0, TY-05).
//
// Not in this slice (T-110 non-goals): the MO-03 indicator slide (the pill
// switches at once, the reduced-motion outcome of MO-03), the icon colour
// (no glyph until ADR-UI-005), the keyboard focus ring (ADR-UI-012).
// BN-05: no badge, counter or dot is ever drawn here (MC-11).

import 'package:bluehesab_mini/design/icons/app_icon.dart';
import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

/// The colour family of an item's active pill (BN-04, ND-05). `primary` is
/// also `accent-finance`.
enum BottomNavAccent { primary, tasks, health, car }

/// One slot of the bar, ready to draw (BN-01, BN-03, BN-06).
class AppBottomNavItem {
  /// Creates a slot.
  const AppBottomNavItem({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.positionLabel,
    required this.accent,
  });

  /// Logical icon (for a destination, `AppIconId.byName(iconId)`).
  final AppIconId icon;

  /// Short title, always visible, never wrapped or cut (BN-03, ND-03).
  final String label;

  /// Full title, announced by assistive technology (BN-06).
  final String semanticLabel;

  /// Position text such as «۳ از ۵», ready from the catalog and the
  /// formatter (BN-06, KN-03).
  final String positionLabel;

  /// Family of the active pill (BN-04).
  final BottomNavAccent accent;
}

/// The bottom navigation bar of Compact and Medium (section 5-2).
class AppBottomNav extends StatelessWidget {
  /// Creates the bar. [items] has 5 slots, or 4 in the minimum case
  /// (BN-01, BN-02, IN-5). [selectedIndex] is null when no slot is active.
  AppBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.semanticLabel,
    required this.onSelect,
  })  : assert(items.length == 4 || items.length == 5,
            'The bar has 5 slots, or 4 in the minimum case (BN-01, IN-5).'),
        assert(
          selectedIndex == null ||
              (selectedIndex >= 0 && selectedIndex < items.length),
          'selectedIndex must name a slot.',
        );

  /// Slots from `start` to `end` (BN-01).
  final List<AppBottomNavItem> items;

  /// The active slot, or null.
  final int? selectedIndex;

  /// The bar's navigation label (BN-06).
  final String semanticLabel;

  /// Called with the index of the tapped slot.
  final ValueChanged<int> onSelect;

  /// Key of the bar's box (tests).
  static const Key barKey = Key('app-bottom-nav');

  /// Key of slot [index]'s tap cell (tests).
  static Key cellKey(int index) => Key('app-bottom-nav-cell-$index');

  /// Key of slot [index]'s pill (tests).
  static Key pillKey(int index) => Key('app-bottom-nav-pill-$index');

  /// Pill width: icon + 2 × `space-4` (BN-04).
  static const double pillWidth =
      DesignTokens.iconLg + 2 * DesignTokens.space4;

  /// Pill height: icon + 2 × `space-1` (BN-04).
  static const double pillHeight =
      DesignTokens.iconLg + 2 * DesignTokens.space1;

  @override
  Widget build(BuildContext context) {
    final TokenColors c = context.colors;
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: DecoratedBox(
        key: barKey,
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(bottom: bottomInset),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: DesignTokens.bottomNavHeight,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = 0; i < items.length; i++)
                    Expanded(
                      child: _Slot(
                        index: i,
                        item: items[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelect(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _subtle(TokenColors c, BottomNavAccent accent) => switch (accent) {
      BottomNavAccent.primary => c.primarySubtle,
      BottomNavAccent.tasks => c.accentTasksSubtle,
      BottomNavAccent.health => c.accentHealthSubtle,
      BottomNavAccent.car => c.accentCarSubtle,
    };

class _Slot extends StatelessWidget {
  const _Slot({
    required this.index,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final AppBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TokenColors c = context.colors;

    // BN-04: shape (the pill) and colour both carry the active state; the
    // label keeps one weight so the width never jumps.
    final Widget pill = Container(
      key: AppBottomNav.pillKey(index),
      width: AppBottomNav.pillWidth,
      height: AppBottomNav.pillHeight,
      alignment: Alignment.center,
      decoration: selected
          ? BoxDecoration(
              color: _subtle(c, item.accent),
              borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
            )
          : null,
      child: AppIcon(item.icon, decorative: true),
    );

    final Widget label = Text(
      item.label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      textAlign: TextAlign.center,
      style: context.text.caption
          .copyWith(color: selected ? c.textPrimary : c.textSecondary),
    );

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.semanticLabel,
      hint: item.positionLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        key: AppBottomNav.cellKey(index),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: DesignTokens.touchMin),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[pill, label],
          ),
        ),
      ),
    );
  }
}
