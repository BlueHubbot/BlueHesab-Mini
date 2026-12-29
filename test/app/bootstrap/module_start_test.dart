// T-105: first-run defaults of `modules.enabled` at app start
// (MODULE_CONTRACT §4; DATA_MODEL §6; I-10). Memory store and the real
// native storage (a temp folder: `path_provider` has no platform channel in
// `flutter test`). Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/app/bootstrap/app_storage_base.dart';
import 'package:bluehesab_mini/app/bootstrap/app_storage_native.dart';
import 'package:bluehesab_mini/app/bootstrap/module_start.dart';
import 'package:bluehesab_mini/app/module_list.dart';
import 'package:bluehesab_mini/core/modules/module_descriptor.dart';
import 'package:bluehesab_mini/core/modules/module_enablement.dart';
import 'package:bluehesab_mini/core/modules/module_registry.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

ModuleDescriptor module(String id, {required bool on}) => ModuleDescriptor(
      id: id,
      defaultEnabled: on,
      migrations: ModuleMigrations(id, <Migration>[
        Migration(1, <String>['CREATE TABLE m_${id}_x (id TEXT)']),
      ]),
    );

DateTime fixedNow() => DateTime.utc(2026, 12, 28, 18, 30);
const String stamp = '2026-12-28T18:30:00.000Z';

/// A store whose every read or write throws (an unreadable file).
final class BrokenStore implements SettingsStore {
  BrokenStore({this.readFails = false});

  final bool readFails;
  int writes = 0;

  @override
  Future<SettingRow?> read(String key) async {
    if (readFails) {
      throw StateError('read failed');
    }
    return null;
  }

  @override
  Future<void> write(SettingRow row) async {
    writes++;
    throw StateError('write failed');
  }

  @override
  Future<List<SettingRow>> readAll() async => const <SettingRow>[];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final ModuleRegistry registry = ModuleRegistry(<ModuleDescriptor>[
    module('budget', on: true),
    module('tasks', on: false),
  ]);

  group('memory store', () {
    test('first run: the row is missing ⇒ the registry defaults are written',
        () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final ModuleEnablement m =
          await startModules(store, registry, clock: fixedNow);
      expect(await store.read(modulesEnabledKeyName),
          const SettingRow(modulesEnabledKeyName, '["budget"]', stamp));
      expect(await m.enabled(), <String>['budget']);
    });

    test('a stored choice is kept: [] (the user disabled budget)', () async {
      const SettingRow row =
          SettingRow(modulesEnabledKeyName, '[]', '2026-12-01T00:00:00.000Z');
      final InMemorySettingsStore store = InMemorySettingsStore(<SettingRow>[row]);
      final ModuleEnablement m =
          await startModules(store, registry, clock: fixedNow);
      expect(await store.read(modulesEnabledKeyName), row);
      expect(await m.enabled(), isEmpty);
    });

    test('an invalid stored value is left untouched (DATA_MODEL §6, I-10) '
        'and reads as the defaults', () async {
      const SettingRow row = SettingRow(
          modulesEnabledKeyName, '{"budget":true}', '2026-12-01T00:00:00.000Z');
      final InMemorySettingsStore store = InMemorySettingsStore(<SettingRow>[row]);
      final ModuleEnablement m =
          await startModules(store, registry, clock: fixedNow);
      expect(await store.read(modulesEnabledKeyName), row);
      expect(await m.enabled(), <String>['budget']);
    });

    test('ids this build does not know are kept (I-10)', () async {
      const SettingRow row = SettingRow(modulesEnabledKeyName,
          '["car","tasks"]', '2026-12-01T00:00:00.000Z');
      final InMemorySettingsStore store = InMemorySettingsStore(<SettingRow>[row]);
      final ModuleEnablement m =
          await startModules(store, registry, clock: fixedNow);
      expect(await store.read(modulesEnabledKeyName), row);
      expect(await m.enabled(), <String>['tasks']);
    });

    test('a second start writes nothing', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      await startModules(store, registry, clock: fixedNow);
      await startModules(store, registry,
          clock: () => DateTime.utc(2027, 1, 1));
      expect((await store.read(modulesEnabledKeyName))!.updatedAt, stamp);
    });

    test('a failing write does not stop the start; the state reads as the '
        'defaults', () async {
      final BrokenStore store = BrokenStore();
      final ModuleEnablement m =
          await startModules(store, registry, clock: fixedNow);
      expect(store.writes, 1);
      expect(await m.enabled(), <String>['budget']);
    });

    test('a failing read does not stop the start', () async {
      final BrokenStore store = BrokenStore(readFails: true);
      await expectLater(
          startModules(store, registry, clock: fixedNow), completes);
      expect(store.writes, 0);
    });

    test("the app's registry: budget is on after a first run", () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final ModuleEnablement m = await startModules(store, appModuleRegistry);
      expect(await m.enabled(), appModuleRegistry.defaultEnabledIds);
      expect(await m.isEnabled('budget'), isTrue);
    });
  });

  group('native storage', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('t105_modules_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('the defaults written on the first run survive a restart; a later '
        'choice is not overwritten', () async {
      final AppStorage first = await openNativeAppStorage(() async => dir);
      expect(first.persistent, isTrue);
      final ModuleEnablement m1 =
          await startModules(first.settings, appModuleRegistry, clock: fixedNow);
      expect(await first.settings.read(modulesEnabledKeyName),
          const SettingRow(modulesEnabledKeyName, '["budget"]', stamp));
      await m1.setEnabled('budget', enabled: false);
      await m1.dispose();
      await first.close();

      final AppStorage second = await openNativeAppStorage(() async => dir);
      expect(second.persistent, isTrue);
      final ModuleEnablement m2 = await startModules(
          second.settings, appModuleRegistry,
          clock: () => DateTime.utc(2027, 1, 1));
      expect(await m2.enabled(), isEmpty);
      expect((await second.settings.read(modulesEnabledKeyName))!.value, '[]');
      await m2.dispose();
      await second.close();
    });
  });
}
