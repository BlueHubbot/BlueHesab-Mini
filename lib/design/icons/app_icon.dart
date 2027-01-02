// T-109: the icon registry and the only icon widget (2-7, RT-03, AD-06).
//
// - ADR-UI-005 is not accepted, so the table 12-1-A interim applies: logical
//   names only, no glyph. `AppIcon` draws an empty square at the token size,
//   so a layout that places icons already has its final geometry.
// - The names are the ADRX-05 coverage list: the fifteen 2-7 names,
//   `nav-<id>` for the ten catalog destinations (ND-01), `nav-more` for the
//   bar's «بیشتر» slot (BN-04, SE-25; T-112) and the badge tone icons of
//   table 7-16-4-A (`check`, `warning`, `error`, `info`).
//   The English spelling of the 2-7 names is a D1 choice (T-109 packet).
// - Only directional icons mirror in RTL (2-7, RT-03).
// - Every icon has a semantic label or is marked decorative (2-7).
// - No icon set is named outside this file (AD-06). When ADR-UI-005 is
//   accepted, only this file changes.

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

/// A logical icon name (2-7). The glyph is chosen by ADR-UI-005.
enum AppIconId {
  // 2-7 directional icons: mirrored in RTL.
  arrow('arrow', mirrorsInRtl: true),
  chevron('chevron', mirrorsInRtl: true),
  back('back', mirrorsInRtl: true),
  forward('forward', mirrorsInRtl: true),
  send('send', mirrorsInRtl: true),
  undo('undo', mirrorsInRtl: true),
  redo('redo', mirrorsInRtl: true),

  // 2-7 semantic icons: never mirrored. `check` is also the success tone.
  clock('clock'),
  chart('chart'),
  check('check'),
  plus('plus'),
  close('close'),
  search('search'),
  camera('camera'),
  mic('mic'),

  // Badge tone icons (table 7-16-4-A), besides `check`.
  warning('warning'),
  error('error'),
  info('info'),

  // Destination icons, `nav-<id>` (5-1, `Destination.iconId`).
  navHome('nav-home'),
  navAccounting('nav-accounting'),
  navBudget('nav-budget'),
  navTasks('nav-tasks'),
  navHealth('nav-health'),
  navCar('nav-car'),
  navMarkets('nav-markets'),
  navAssistant('nav-assistant'),
  navReports('nav-reports'),
  navSettings('nav-settings'),

  // The bottom bar's «بیشتر» slot (BN-04, ADRX-05, SE-25): not a
  // destination, never mirrored.
  navMore('nav-more');

  const AppIconId(this.logicalName, {this.mirrorsInRtl = false});

  /// The logical name, as the spec writes it (for example `nav-home`).
  final String logicalName;

  /// True only for the 2-7 directional icons (RT-03).
  final bool mirrorsInRtl;

  /// The entry for [name], or null when the registry has no such name
  /// (RKX-07).
  static AppIconId? byName(String name) => _byName[name];

  static final Map<String, AppIconId> _byName = <String, AppIconId>{
    for (final AppIconId id in AppIconId.values) id.logicalName: id,
  };
}

/// The three icon sizes (`icon-sm` 16, `icon-md` 20, `icon-lg` 24).
enum AppIconSize {
  sm(DesignTokens.iconSm),
  md(DesignTokens.iconMd),
  lg(DesignTokens.iconLg);

  const AppIconSize(this.dimension);

  /// The side of the square, from the token.
  final double dimension;
}

/// The only widget that draws an icon (AD-06). Give either
/// [semanticLabel] (from the copy catalog) or `decorative: true` (2-7).
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.id, {
    super.key,
    this.size = AppIconSize.lg,
    this.semanticLabel,
    this.decorative = false,
  }) : assert(
          (semanticLabel != null) != decorative,
          'An icon has a semantic label or is decorative, not both (2-7).',
        );

  final AppIconId id;
  final AppIconSize size;
  final String? semanticLabel;
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    // Interim (table 12-1-A): no glyph yet, only the token-sized box.
    Widget box = SizedBox(width: size.dimension, height: size.dimension);
    if (id.mirrorsInRtl && Directionality.of(context) == TextDirection.rtl) {
      box = Transform.flip(flipX: true, child: box);
    }
    if (decorative) {
      return ExcludeSemantics(child: box);
    }
    return Semantics(label: semanticLabel, image: true, child: box);
  }
}
