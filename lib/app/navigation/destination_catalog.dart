// T-106: the one destination catalog of the app (UI spec 5-1, ND-01).
//
// - The ten destinations of table 5-1, in table order; that order is also
//   the order of `MorePage` and of the sidebar groups (5-1, BN-07, SB-02).
// - Titles are copy keys, never text (ND-03, CM-10): `nav.<id>.title` and
//   `nav.<id>.short`. Icons are logical ids (`nav-<id>`; glyph by
//   ADR-UI-005). Accents name a token family, never a colour (ND-05, TK-13).
// - Routes are the logical names of ND-04; the routing library is chosen by
//   an ADR, so nothing here depends on one.
// - Every navigation surface (bottom bar, sidebar, More, search, QuickAdd,
//   module settings) is built from this list and the modules' enabled state
//   (ND-01, MDC-A4). Do not repeat the list anywhere else.
//
// Platform-neutral: no `dart:io`, no widget, so the web demo compiles it.

/// The ten destinations of the UI constitution (5-1). Adding or removing
/// one needs an ADR (ND-02).
enum DestinationId {
  home,
  accounting,
  budget,
  tasks,
  health,
  car,
  markets,
  assistant,
  reports,
  settings,
}

/// The accent family a destination's page uses (ND-05): `primary` or one of
/// the `accent-*` token families.
enum ModuleAccent { primary, finance, tasks, health, car }

/// The sidebar group of a destination (SB-02). `none`: `home`, shown above
/// the groups; `topbar`: `settings`, shown in the top bar, not the sidebar.
enum NavGroup { none, finance, life, assistant, topbar }

/// One row of table 5-1.
final class Destination {
  const Destination({
    required this.id,
    required this.accent,
    required this.alwaysOn,
    required this.pinnable,
    required this.group,
  });

  final DestinationId id;

  /// Always on: no switch, never stored in `modules.enabled` (ND-02,
  /// MODULE_CONTRACT §1).
  final bool alwaysOn;

  /// May occupy a pinned slot of the bottom bar (BN-02).
  final bool pinnable;

  final ModuleAccent accent;
  final NavGroup group;

  /// The module id of an optional destination, and the `nav.<id>.*` keys.
  String get key => id.name;

  /// Copy key of the full title (sidebar, header, More; ND-03).
  String get titleKey => 'nav.$key.title';

  /// Copy key of the short title (bottom-bar label only; ≤ 9 characters,
  /// ND-03).
  String get shortTitleKey => 'nav.$key.short';

  /// Logical icon id (glyph chosen by ADR-UI-005).
  String get iconId => 'nav-$key';

  /// Logical route (ND-04).
  String get route => '/$key';
}

/// The logical route of `MorePage`, the fixed last bottom-bar slot (ND-04,
/// BN-01). It is not a destination of the catalog.
const String moreRoute = '/more';

/// Table 5-1, in table order (ND-01).
const List<Destination> destinationCatalog = <Destination>[
  Destination(
    id: DestinationId.home,
    accent: ModuleAccent.primary,
    alwaysOn: true,
    pinnable: false,
    group: NavGroup.none,
  ),
  Destination(
    id: DestinationId.accounting,
    accent: ModuleAccent.finance,
    alwaysOn: true,
    pinnable: false,
    group: NavGroup.finance,
  ),
  Destination(
    id: DestinationId.budget,
    accent: ModuleAccent.finance,
    alwaysOn: false,
    pinnable: true,
    group: NavGroup.finance,
  ),
  Destination(
    id: DestinationId.tasks,
    accent: ModuleAccent.tasks,
    alwaysOn: false,
    pinnable: true,
    group: NavGroup.life,
  ),
  Destination(
    id: DestinationId.health,
    accent: ModuleAccent.health,
    alwaysOn: false,
    pinnable: true,
    group: NavGroup.life,
  ),
  Destination(
    id: DestinationId.car,
    accent: ModuleAccent.car,
    alwaysOn: false,
    pinnable: true,
    group: NavGroup.life,
  ),
  Destination(
    id: DestinationId.markets,
    accent: ModuleAccent.finance,
    alwaysOn: false,
    pinnable: true,
    group: NavGroup.finance,
  ),
  Destination(
    id: DestinationId.assistant,
    accent: ModuleAccent.primary,
    alwaysOn: false,
    pinnable: true,
    group: NavGroup.assistant,
  ),
  Destination(
    id: DestinationId.reports,
    accent: ModuleAccent.finance,
    alwaysOn: true,
    pinnable: true,
    group: NavGroup.finance,
  ),
  Destination(
    id: DestinationId.settings,
    accent: ModuleAccent.primary,
    alwaysOn: true,
    pinnable: false,
    group: NavGroup.topbar,
  ),
];

/// The catalog row of [id].
Destination destinationOf(DestinationId id) =>
    destinationCatalog.firstWhere((Destination d) => d.id == id);
