// T-106: the lists every navigation surface shows, computed only from the
// catalog (ND-01) and the modules' enabled state (MDC-A4, DM-01).
//
// - `enabledDestinations`: always-on destinations plus each optional one
//   whose module is enabled in this build. A disabled or absent module
//   leaves no trace (DM-01; section 5, decision 3).
// - `effectivePins`: BN-02 verbatim (spec sketch and its seven vectors).
// - `bottomBarDestinations`: BN-01 slots 1–4; slot 5 is always More
//   (`moreRoute`), added by the shell.
// - `moreDestinations`: BN-07 part 1. `settings` has its own row there.
// - `sidebarGroups`: SB-02 order; empty groups hidden (SB-03); `settings`
//   is in the top bar (TB-01), not the sidebar.
//
// Pure functions: no storage, no widget. The user's pins are an input; a
// pin list is never cleaned when a module is disabled (BN-02), so callers
// pass it as stored.

import 'package:bluehesab_mini/app/navigation/destination_catalog.dart';

/// BN-02 fallback order for empty or invalid pin slots.
const List<DestinationId> fallbackPins = <DestinationId>[
  DestinationId.assistant,
  DestinationId.tasks,
  DestinationId.budget,
  DestinationId.reports,
  DestinationId.markets,
  DestinationId.health,
  DestinationId.car,
];

/// BN-02 default pins.
const List<DestinationId> defaultPins = <DestinationId>[
  DestinationId.assistant,
  DestinationId.tasks,
];

/// Number of pinned bottom-bar slots (BN-01).
const int pinSlotCount = 2;

/// Always-on destinations plus the optional destinations whose module id is
/// in [enabledModuleIds] (for example `ModuleEnablement.enabled()`). Ids
/// that are not optional destinations add nothing (DM-01). Catalog order.
Set<DestinationId> enabledDestinations(Iterable<String> enabledModuleIds) {
  final Set<String> on = enabledModuleIds.toSet();
  return <DestinationId>{
    for (final Destination d in destinationCatalog)
      if (d.alwaysOn || on.contains(d.key)) d.id,
  };
}

/// BN-02: the two pinned slots, from [userPins] first (pinnable, enabled,
/// no duplicate) and then from [fallbackPins].
List<DestinationId> effectivePins(
  List<DestinationId> userPins,
  Set<DestinationId> enabled,
) {
  final List<DestinationId> out = <DestinationId>[];
  for (final DestinationId id in userPins) {
    if (out.length == pinSlotCount) {
      break;
    }
    if (destinationOf(id).pinnable &&
        enabled.contains(id) &&
        !out.contains(id)) {
      out.add(id);
    }
  }
  for (final DestinationId id in fallbackPins) {
    if (out.length == pinSlotCount) {
      break;
    }
    if (enabled.contains(id) && !out.contains(id)) {
      out.add(id);
    }
  }
  return out;
}

/// BN-01 slots from `start` to `end` without the fixed last More slot:
/// home, accounting, then the effective pins.
List<DestinationId> bottomBarDestinations(
  List<DestinationId> userPins,
  Set<DestinationId> enabled,
) =>
    <DestinationId>[
      DestinationId.home,
      DestinationId.accounting,
      ...effectivePins(userPins, enabled),
    ];

/// BN-07 part 1: enabled destinations that are not in [bar], in catalog
/// order, without `settings` (More shows it as its own row).
List<DestinationId> moreDestinations(
  List<DestinationId> bar,
  Set<DestinationId> enabled,
) =>
    <DestinationId>[
      for (final Destination d in destinationCatalog)
        if (enabled.contains(d.id) &&
            !bar.contains(d.id) &&
            d.id != DestinationId.settings)
          d.id,
    ];

/// One sidebar group with its enabled members in catalog order (SB-02).
final class SidebarGroup {
  const SidebarGroup(this.group, this.members);

  final NavGroup group;
  final List<DestinationId> members;
}

/// SB-02 group order below `home`.
const List<NavGroup> sidebarGroupOrder = <NavGroup>[
  NavGroup.finance,
  NavGroup.life,
  NavGroup.assistant,
];

/// SB-02/SB-03: the sidebar below the brand mark and QuickAdd. The first
/// entry is the ungrouped `home`; then each group of [sidebarGroupOrder]
/// that has an enabled member. `settings` never appears (TB-01).
List<SidebarGroup> sidebarGroups(Set<DestinationId> enabled) =>
    <SidebarGroup>[
      const SidebarGroup(NavGroup.none, <DestinationId>[DestinationId.home]),
      for (final NavGroup g in sidebarGroupOrder)
        if (_membersOf(g, enabled).isNotEmpty)
          SidebarGroup(g, _membersOf(g, enabled)),
    ];

List<DestinationId> _membersOf(NavGroup g, Set<DestinationId> enabled) =>
    <DestinationId>[
      for (final Destination d in destinationCatalog)
        if (d.group == g && enabled.contains(d.id)) d.id,
    ];
