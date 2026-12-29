// T-106: the destination catalog (UI spec 5-1, ND-01…ND-05) and the lists
// built from it: BN-01/BN-02 (bottom bar and its seven vectors), BN-07
// (More), SB-02/SB-03 (sidebar), DM-01, MDC-A4. Pure data; no widget.

import 'package:bluehesab_mini/app/module_list.dart';
import 'package:bluehesab_mini/app/navigation/destination_catalog.dart';
import 'package:bluehesab_mini/app/navigation/navigation_lists.dart';
import 'package:bluehesab_mini/core/modules/module_descriptor.dart';
import 'package:flutter_test/flutter_test.dart';

typedef CatalogRow = (DestinationId, ModuleAccent, bool, bool, NavGroup);

// Table 5-1: id, accent, always on, pinnable, sidebar group.
const List<CatalogRow> table51 = <CatalogRow>[
  (DestinationId.home, ModuleAccent.primary, true, false, NavGroup.none),
  (DestinationId.accounting, ModuleAccent.finance, true, false, NavGroup.finance),
  (DestinationId.budget, ModuleAccent.finance, false, true, NavGroup.finance),
  (DestinationId.tasks, ModuleAccent.tasks, false, true, NavGroup.life),
  (DestinationId.health, ModuleAccent.health, false, true, NavGroup.life),
  (DestinationId.car, ModuleAccent.car, false, true, NavGroup.life),
  (DestinationId.markets, ModuleAccent.finance, false, true, NavGroup.finance),
  (DestinationId.assistant, ModuleAccent.primary, false, true, NavGroup.assistant),
  (DestinationId.reports, ModuleAccent.finance, true, true, NavGroup.finance),
  (DestinationId.settings, ModuleAccent.primary, true, false, NavGroup.topbar),
];

const DestinationId home = DestinationId.home;
const DestinationId accounting = DestinationId.accounting;
const DestinationId budget = DestinationId.budget;
const DestinationId tasks = DestinationId.tasks;
const DestinationId health = DestinationId.health;
const DestinationId car = DestinationId.car;
const DestinationId markets = DestinationId.markets;
const DestinationId assistant = DestinationId.assistant;
const DestinationId reports = DestinationId.reports;
const DestinationId settings = DestinationId.settings;

const List<String> allOptional = <String>[
  'budget',
  'tasks',
  'health',
  'car',
  'markets',
  'assistant',
];

Set<DestinationId> on(List<String> moduleIds) =>
    enabledDestinations(moduleIds);

void main() {
  group('catalog (5-1, ND-01…ND-05)', () {
    test('ten destinations in table order with the table values', () {
      expect(destinationCatalog.length, table51.length);
      expect(DestinationId.values.length, 10);
      for (int i = 0; i < table51.length; i++) {
        final Destination d = destinationCatalog[i];
        final CatalogRow r = table51[i];
        expect(d.id, r.$1, reason: 'order at $i');
        expect(d.accent, r.$2, reason: '${d.id} accent (ND-05)');
        expect(d.alwaysOn, r.$3, reason: '${d.id} always on (ND-02)');
        expect(d.pinnable, r.$4, reason: '${d.id} pinnable (BN-02)');
        expect(d.group, r.$5, reason: '${d.id} group (SB-02)');
      }
    });

    test('keys, icon ids and logical routes (ND-03, ND-04)', () {
      expect(<String>[for (final Destination d in destinationCatalog) d.route],
          <String>[
            '/home',
            '/accounting',
            '/budget',
            '/tasks',
            '/health',
            '/car',
            '/markets',
            '/assistant',
            '/reports',
            '/settings',
          ]);
      expect(moreRoute, '/more');
      final Destination b = destinationOf(budget);
      expect(b.titleKey, 'nav.budget.title');
      expect(b.shortTitleKey, 'nav.budget.short');
      expect(b.iconId, 'nav-budget');
    });

    test('always-on and optional ids equal MODULE_CONTRACT §1', () {
      expect(<String>{
        for (final Destination d in destinationCatalog)
          if (d.alwaysOn) d.key,
      }, coreDestinationIds);
      expect(<String>{
        for (final Destination d in destinationCatalog)
          if (!d.alwaysOn) d.key,
      }, optionalModuleIds);
    });
  });

  group('enabled set (DM-01, MDC-A4)', () {
    test('no module ⇒ only the four always-on destinations', () {
      expect(on(const <String>[]), <DestinationId>{
        home,
        accounting,
        reports,
        settings,
      });
    });

    test('an enabled module adds its destination; unknown and core ids add '
        'nothing', () {
      expect(on(const <String>['budget', 'boat', 'home']),
          <DestinationId>{home, accounting, budget, reports, settings});
    });

    test('catalog order', () {
      expect(on(const <String>['assistant', 'budget']).toList(),
          <DestinationId>[home, accounting, budget, assistant, reports, settings]);
    });
  });

  group('bottom bar (BN-01, BN-02 vectors)', () {
    // Each vector: enabled optional modules, user pins, bar start→end
    // without the fixed More slot.
    const List<(String, List<String>, List<DestinationId>, List<DestinationId>)>
        vectors =
        <(String, List<String>, List<DestinationId>, List<DestinationId>)>[
      ('all', allOptional, <DestinationId>[assistant, tasks],
          <DestinationId>[home, accounting, assistant, tasks]),
      ('all but assistant',
          <String>['budget', 'tasks', 'health', 'car', 'markets'],
          <DestinationId>[assistant, tasks],
          <DestinationId>[home, accounting, tasks, budget]),
      ('budget, health, car, markets',
          <String>['budget', 'health', 'car', 'markets'],
          <DestinationId>[assistant, tasks],
          <DestinationId>[home, accounting, budget, reports]),
      ('none', <String>[], <DestinationId>[assistant, tasks],
          <DestinationId>[home, accounting, reports]),
      ('all but car',
          <String>['budget', 'tasks', 'health', 'markets', 'assistant'],
          <DestinationId>[car, health],
          <DestinationId>[home, accounting, health, assistant]),
      ('all', allOptional, <DestinationId>[tasks, tasks, markets],
          <DestinationId>[home, accounting, tasks, markets]),
      ('all', allOptional, <DestinationId>[home, settings, tasks],
          <DestinationId>[home, accounting, tasks, assistant]),
    ];

    for (int i = 0; i < vectors.length; i++) {
      final (String name, List<String> mods, List<DestinationId> pins,
          List<DestinationId> bar) = vectors[i];
      test('vector ${i + 1}: $name, pins $pins', () {
        expect(bottomBarDestinations(pins, on(mods)), bar);
        expect(effectivePins(pins, on(mods)), bar.sublist(2));
      });
    }

    test('default pins are [assistant, tasks]', () {
      expect(defaultPins, <DestinationId>[assistant, tasks]);
    });

    test('the pin list is an input and is not changed (BN-02)', () {
      final List<DestinationId> pins = <DestinationId>[car, health];
      effectivePins(pins, on(const <String>[]));
      expect(pins, <DestinationId>[car, health]);
    });

    test("the app's registry with default pins: home, accounting, budget, "
        'reports', () {
      final Set<DestinationId> enabled =
          enabledDestinations(appModuleRegistry.defaultEnabledIds);
      expect(bottomBarDestinations(defaultPins, enabled),
          <DestinationId>[home, accounting, budget, reports]);
    });
  });

  group('More page (BN-07 part 1)', () {
    test('enabled destinations not in the bar, catalog order, no settings',
        () {
      final Set<DestinationId> enabled = on(allOptional);
      final List<DestinationId> bar =
          bottomBarDestinations(defaultPins, enabled);
      expect(moreDestinations(bar, enabled),
          <DestinationId>[budget, health, car, markets, reports]);
    });

    test('no module: More lists nothing but its fixed rows', () {
      final Set<DestinationId> enabled = on(const <String>[]);
      expect(
          moreDestinations(bottomBarDestinations(defaultPins, enabled), enabled),
          isEmpty);
    });
  });

  group('sidebar (SB-02, SB-03)', () {
    List<(NavGroup, List<DestinationId>)> flat(Set<DestinationId> e) =>
        <(NavGroup, List<DestinationId>)>[
          for (final SidebarGroup g in sidebarGroups(e)) (g.group, g.members),
        ];

    test('all modules: home, finance, life, assistant; no settings', () {
      expect(flat(on(allOptional)), <(NavGroup, List<DestinationId>)>[
        (NavGroup.none, <DestinationId>[home]),
        (NavGroup.finance, <DestinationId>[accounting, budget, markets, reports]),
        (NavGroup.life, <DestinationId>[tasks, health, car]),
        (NavGroup.assistant, <DestinationId>[assistant]),
      ]);
    });

    test('a group without enabled members is absent', () {
      expect(flat(on(const <String>['budget'])),
          <(NavGroup, List<DestinationId>)>[
        (NavGroup.none, <DestinationId>[home]),
        (NavGroup.finance, <DestinationId>[accounting, budget, reports]),
      ]);
    });
  });
}
