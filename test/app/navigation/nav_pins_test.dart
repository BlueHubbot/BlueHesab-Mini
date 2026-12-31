// T-108: `nav.pins` (DATA_MODEL §6) read and save, BN-02 (default, never
// cleaned on disable, comes back on enable) and BN-08 (at most two picks,
// slot order, fewer than two filled by the fallback list).

import 'package:bluehesab_mini/app/navigation/destination_catalog.dart';
import 'package:bluehesab_mini/app/navigation/nav_pins.dart';
import 'package:bluehesab_mini/app/navigation/navigation_lists.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

const DestinationId home = DestinationId.home;
const DestinationId accounting = DestinationId.accounting;
const DestinationId budget = DestinationId.budget;
const DestinationId tasks = DestinationId.tasks;
const DestinationId car = DestinationId.car;
const DestinationId assistant = DestinationId.assistant;
const DestinationId reports = DestinationId.reports;
const DestinationId settings = DestinationId.settings;

const String stamp = '2026-12-31T00:00:00.000Z';

InMemorySettingsStore storeWith(String? value) =>
    InMemorySettingsStore(<SettingRow>[
      if (value != null) SettingRow(navPinsKeyName, value, stamp),
    ]);

void main() {
  group('nav.pins read (T-108; DATA_MODEL §6, BN-02)', () {
    test('missing row reads as the BN-02 default [assistant, tasks]',
        () async {
      final InMemorySettingsStore store = storeWith(null);
      expect(await NavPins(Settings(store)).stored(),
          <DestinationId>[assistant, tasks]);
      expect(await store.read(navPinsKeyName), isNull);
    });

    for (final String bad in <String>[
      '"budget"',
      '{"a":1}',
      '["budget",3]',
      'not json',
      'null',
    ]) {
      test('invalid value $bad reads as the default; row unchanged', () async {
        final InMemorySettingsStore store = storeWith(bad);
        expect(await NavPins(Settings(store)).stored(),
            <DestinationId>[assistant, tasks]);
        expect((await store.read(navPinsKeyName))!.value, bad);
      });
    }

    test('known ids in stored order; unknown strings skipped, row kept',
        () async {
      const String raw = '["car","later_module","budget"]';
      final InMemorySettingsStore store = storeWith(raw);
      expect(await NavPins(Settings(store)).stored(),
          <DestinationId>[car, budget]);
      expect((await store.read(navPinsKeyName))!.value, raw);
      expect((await store.read(navPinsKeyName))!.updatedAt, stamp);
    });

    test('an empty stored list reads as empty (fallback fills the bar)',
        () async {
      final NavPins pins = NavPins(Settings(storeWith('[]')));
      final List<DestinationId> stored = await pins.stored();
      expect(stored, isEmpty);
      expect(
          bottomBarDestinations(stored, <DestinationId>{
            home, accounting, reports, settings, assistant, tasks, budget,
          }),
          <DestinationId>[home, accounting, assistant, tasks]);
    });
  });

  group('nav.pins save (T-108; BN-08)', () {
    for (final List<DestinationId> picks in <List<DestinationId>>[
      <DestinationId>[],
      <DestinationId>[reports],
      <DestinationId>[car, budget],
    ]) {
      test('accepts $picks and writes the names in slot order', () async {
        final InMemorySettingsStore store = storeWith(null);
        final NavPins pins = NavPins(Settings(store));
        await pins.save(picks);
        expect((await store.read(navPinsKeyName))!.value,
            '[${picks.map((DestinationId d) => '"${d.name}"').join(',')}]');
        expect(await pins.stored(), picks);
      });
    }

    for (final (String why, List<DestinationId> picks) in <(
      String,
      List<DestinationId>
    )>[
      ('three picks', <DestinationId>[budget, car, tasks]),
      ('a duplicate', <DestinationId>[car, car]),
      ('home is not pinnable', <DestinationId>[home]),
      ('accounting is not pinnable', <DestinationId>[budget, accounting]),
      ('settings is not pinnable', <DestinationId>[settings]),
    ]) {
      test('rejects $why and writes nothing', () async {
        const String before = '["budget","car"]';
        final InMemorySettingsStore store = storeWith(before);
        final NavPins pins = NavPins(Settings(store));
        await expectLater(pins.save(picks), throwsArgumentError);
        expect((await store.read(navPinsKeyName))!.value, before);
      });
    }

    test('save emits the new picks on changes', () async {
      final NavPins pins = NavPins(Settings(storeWith(null)));
      final Future<List<DestinationId>> next = pins.changes.first;
      await pins.save(<DestinationId>[budget]);
      expect(await next, <DestinationId>[budget]);
      await pins.dispose();
    });
  });

  test('BN-02 round trip: disabled pin is kept and comes back on enable',
      () async {
    final InMemorySettingsStore store = storeWith(null);
    final NavPins pins = NavPins(Settings(store));
    await pins.save(<DestinationId>[budget, car]);

    // `car` disabled: nothing writes nav.pins; the bar skips it.
    final Set<DestinationId> carOff = enabledDestinations(
        <String>['budget', 'tasks', 'health', 'markets', 'assistant']);
    expect(bottomBarDestinations(await pins.stored(), carOff),
        <DestinationId>[home, accounting, budget, assistant]);
    expect((await store.read(navPinsKeyName))!.value, '["budget","car"]');

    // `car` enabled again: the previous pin is back.
    final Set<DestinationId> carOn = enabledDestinations(<String>[
      'budget', 'tasks', 'health', 'car', 'markets', 'assistant',
    ]);
    expect(bottomBarDestinations(await pins.stored(), carOn),
        <DestinationId>[home, accounting, budget, car]);
  });

  test('the key default equals BN-02 defaultPins', () {
    expect(navPinsKey.key, 'nav.pins');
    expect(navPinsKey.defaultValue,
        <String>[for (final DestinationId d in defaultPins) d.name]);
  });
}
