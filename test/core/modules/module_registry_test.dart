// T-103: ModuleRegistry validation and the `modules.enabled` state
// (MODULE_CONTRACT §1, §3, §4, MDC-A3, MDC-A6, MDC-T7; DATA_MODEL §6;
// DM-03/DM-04 state only; I-10). Core-only: fake descriptors, no module
// import (MDC-A2). Synthetic data only.

import 'dart:convert';

import 'package:bluehesab_mini/core/modules/module_descriptor.dart';
import 'package:bluehesab_mini/core/modules/module_enablement.dart';
import 'package:bluehesab_mini/core/modules/module_registry.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

ModuleDescriptor fake(String id, {bool on = true, String? stepsOf}) =>
    ModuleDescriptor(
      id: id,
      defaultEnabled: on,
      migrations: ModuleMigrations(stepsOf ?? id, const <Migration>[
        Migration(1, <String>['CREATE TABLE m_x (id TEXT)']),
      ]),
    );

final DateTime fixedNow = DateTime.utc(2026, 12, 27, 18, 30);

void main() {
  group('ModuleRegistry (MDC-A3, §1, §3)', () {
    test('keeps list order; ids, migrations, defaults', () {
      final ModuleRegistry r = ModuleRegistry(<ModuleDescriptor>[
        fake('tasks', on: false),
        fake('budget'),
      ]);
      expect(r.ids, <String>['tasks', 'budget']);
      expect(r.migrations.map((ModuleMigrations m) => m.moduleId),
          <String>['tasks', 'budget']);
      expect(r.defaultEnabledIds, <String>['budget']);
      expect(r.contains('budget'), isTrue);
      expect(r.contains('car'), isFalse);
      expect(r.descriptor('tasks')!.schemaVersion, 1);
      expect(r.descriptor('home'), isNull);
    });

    test('an empty registry is valid (MDC-A6, MDC-T7)', () {
      final ModuleRegistry r = ModuleRegistry(const <ModuleDescriptor>[]);
      expect(r.ids, isEmpty);
      expect(r.migrations, isEmpty);
      expect(r.defaultEnabledIds, isEmpty);
    });

    test('rejects a duplicate id', () {
      expect(
          () => ModuleRegistry(
              <ModuleDescriptor>[fake('budget'), fake('budget')]),
          throwsA(isA<ModuleRegistryException>()));
    });

    test('rejects every core id (ND-02)', () {
      for (final String id in coreDestinationIds) {
        expect(() => ModuleRegistry(<ModuleDescriptor>[fake(id)]),
            throwsA(isA<ModuleRegistryException>()),
            reason: id);
      }
    });

    test('rejects an id outside the optional set of §1', () {
      expect(() => ModuleRegistry(<ModuleDescriptor>[fake('savings')]),
          throwsA(isA<ModuleRegistryException>()));
    });

    test('rejects steps that belong to another module id', () {
      expect(
          () => ModuleRegistry(
              <ModuleDescriptor>[fake('budget', stepsOf: 'tasks')]),
          throwsA(isA<ModuleRegistryException>()));
    });

    test('the descriptor list cannot be changed afterwards', () {
      final ModuleRegistry r =
          ModuleRegistry(<ModuleDescriptor>[fake('budget')]);
      expect(() => r.descriptors.add(fake('tasks')), throwsUnsupportedError);
    });
  });

  group('ModuleEnablement (§4, DATA_MODEL §6)', () {
    late InMemorySettingsStore store;
    late Settings settings;
    final ModuleRegistry registry = ModuleRegistry(<ModuleDescriptor>[
      fake('budget'),
      fake('tasks', on: false),
    ]);

    setUp(() {
      store = InMemorySettingsStore();
      settings = Settings(store, clock: () => fixedNow);
    });

    Future<String?> raw() async =>
        (await store.read(modulesEnabledKeyName))?.value;

    Future<void> put(String json) => store.write(
        SettingRow(modulesEnabledKeyName, json, '2026-12-01T00:00:00.000Z'));

    test('missing row reads as the registry defaults; nothing is written',
        () async {
      final ModuleEnablement e = ModuleEnablement(registry, settings);
      expect(await e.enabled(), <String>['budget']);
      expect(await e.isEnabled('budget'), isTrue);
      expect(await e.isEnabled('tasks'), isFalse);
      expect(await raw(), isNull);
    });

    test('ensureDefaults writes the defaults only when the row is missing',
        () async {
      final ModuleEnablement e = ModuleEnablement(registry, settings);
      expect(await e.ensureDefaults(), isTrue);
      expect(jsonDecode((await raw())!), <String>['budget']);
      expect((await store.read(modulesEnabledKeyName))!.updatedAt,
          '2026-12-27T18:30:00.000Z');
      await put('[]');
      expect(await e.ensureDefaults(), isFalse);
      expect(await raw(), '[]');
      expect(await e.enabled(), isEmpty);
    });

    test('ensureDefaults leaves an invalid row as it is', () async {
      await put('"budget"');
      final ModuleEnablement e = ModuleEnablement(registry, settings);
      expect(await e.ensureDefaults(), isFalse);
      expect(await raw(), '"budget"');
    });

    for (final String bad in <String>['not json', '{"a":1}', '["budget",1]',
        '"budget"', 'null']) {
      test('invalid value $bad reads as the defaults; row unchanged',
          () async {
        await put(bad);
        final ModuleEnablement e = ModuleEnablement(registry, settings);
        expect(await e.enabled(), <String>['budget']);
        expect(await raw(), bad);
      });
    }

    test('reports in registry order, ignoring unknown and core ids', () async {
      await put('["home","car","tasks","budget"]');
      final ModuleEnablement e = ModuleEnablement(registry, settings);
      expect(await e.enabled(), <String>['budget', 'tasks']);
      expect(await e.isEnabled('car'), isFalse);
      expect(await e.isEnabled('home'), isFalse);
    });

    test('disable then enable (DM-03/DM-04): writes only modules.enabled, '
        'emits each state, idempotent', () async {
      await store.write(const SettingRow(
          'ui.theme', '"plum"', '2026-12-01T00:00:00.000Z'));
      final ModuleEnablement e = ModuleEnablement(registry, settings);
      final List<List<String>> seen = <List<String>>[];
      e.changes.listen(seen.add);

      await e.setEnabled('budget', enabled: false);
      expect(await e.enabled(), isEmpty);
      await e.setEnabled('budget', enabled: false);
      expect(jsonDecode((await raw())!), isEmpty);
      await e.setEnabled('budget', enabled: true);
      await e.setEnabled('budget', enabled: true);
      expect(jsonDecode((await raw())!), <String>['budget']);
      await e.setEnabled('tasks', enabled: true);
      expect(await e.enabled(), <String>['budget', 'tasks']);
      await e.dispose();

      expect(seen, <List<String>>[
        <String>[],
        <String>[],
        <String>['budget'],
        <String>['budget'],
        <String>['budget', 'tasks'],
      ]);
      final List<SettingRow> rows = await store.readAll();
      expect(rows.map((SettingRow r) => r.key).toSet(),
          <String>{'ui.theme', modulesEnabledKeyName});
      expect((await store.read('ui.theme'))!.value, '"plum"');
    });

    test('unknown ids survive every write (DATA_MODEL §6, I-10); '
        'core ids are never stored', () async {
      await put('["car","home","budget"]');
      final ModuleEnablement e = ModuleEnablement(registry, settings);
      await e.setEnabled('budget', enabled: false);
      expect(jsonDecode((await raw())!), <String>['car']);
      await e.setEnabled('budget', enabled: true);
      expect(jsonDecode((await raw())!), <String>['car', 'budget']);
      expect(await e.enabled(), <String>['budget']);
    });

    test('a core id or a module absent from the build is refused', () async {
      final ModuleEnablement e = ModuleEnablement(registry, settings);
      await expectLater(
          e.setEnabled('home', enabled: false), throwsArgumentError);
      await expectLater(
          e.setEnabled('car', enabled: true), throwsArgumentError);
      expect(await raw(), isNull);
    });

    test('an empty registry (MDC-T7): nothing enabled, defaults = []',
        () async {
      final ModuleEnablement e = ModuleEnablement(
          ModuleRegistry(const <ModuleDescriptor>[]), settings);
      expect(await e.enabled(), isEmpty);
      expect(await e.ensureDefaults(), isTrue);
      expect(await raw(), '[]');
    });
  });
}
