// T-070: the SQLite settings store (T-067 port; DATA_MODEL §5, §6;
// ADR-0003). One contract suite runs on both stores; restart from the same
// file; theme rows (T-069) round trip through `Settings` on SQLite.
// Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/settings/sqlite_settings_store.dart';
import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

const String t1 = '2026-12-11T06:00:00.000Z';
const String t2 = '2026-12-11T07:00:00.000Z';
final DateTime fixedNow = DateTime.utc(2026, 12, 11, 6);

/// The same expectations for every [SettingsStore] (T-067 contract).
void storeContract(
  String name,
  Future<(SettingsStore, Future<void> Function())> Function() open,
) {
  group('SettingsStore contract: $name', () {
    late SettingsStore store;
    late Future<void> Function() close;
    setUp(() async => (store, close) = await open());
    tearDown(() => close());

    test('a missing key reads as null; an empty store lists nothing',
        () async {
      expect(await store.read('ui.theme'), isNull);
      expect(await store.readAll(), isEmpty);
    });

    test('write then read returns the row as stored', () async {
      const SettingRow row = SettingRow('ui.theme', '"plum"', t1);
      await store.write(row);
      expect(await store.read('ui.theme'), row);
    });

    test('a second write replaces the row in place: one row, first position',
        () async {
      await store.write(const SettingRow('ui.theme', '"plum"', t1));
      await store.write(const SettingRow('ui.calendar', '"jalali"', t1));
      await store.write(const SettingRow('ui.theme', '"glow"', t2));
      expect(await store.readAll(), const <SettingRow>[
        SettingRow('ui.theme', '"glow"', t2),
        SettingRow('ui.calendar', '"jalali"', t1),
      ]);
    });

    test('unknown keys are kept and listed (DATA_MODEL §6)', () async {
      await store.write(const SettingRow('x.future', '{"a":1}', t1));
      final Settings s = Settings(store, clock: () => fixedNow);
      await s.write(SettingsKeys.theme, ThemeChoice.clay);
      expect((await store.readAll()).map((SettingRow r) => r.key),
          <String>['x.future', 'ui.theme']);
      expect(await store.read('x.future'),
          const SettingRow('x.future', '{"a":1}', t1));
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  storeContract('in memory', () async {
    return (InMemorySettingsStore(), () async {});
  });

  storeContract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    return (SqliteSettingsStore(db), db.close);
  });

  group('SQLite on a file', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('t070_settings_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('restart: rows survive close and reopen of the same file', () async {
      final File path = File('${dir.path}/app.sqlite');
      final AppDatabase first = openAppDatabase(path);
      await SqliteSettingsStore(first)
          .write(const SettingRow('ui.weekStart', '"sat"', t1));
      await first.close();

      final AppDatabase second = openAppDatabase(path);
      expect(await SqliteSettingsStore(second).readAll(),
          const <SettingRow>[SettingRow('ui.weekStart', '"sat"', t1)]);
      expect(await second.userVersion(), appMigrations.length);
      await second.close();
    });

    test('theme rows round trip through Settings across a restart (T-069)',
        () async {
      final File path = File('${dir.path}/theme.sqlite');
      final ThemeSchedule schedule = ThemeSchedule.tryCreate(<ThemeSlot>[
        ThemeSlot(7 * 60, NamedTheme.ivory),
        ThemeSlot(20 * 60 + 30, NamedTheme.glow),
      ])!;
      final CustomThemeColors colors = CustomThemeColors(
          bg: 0xF5F2EA, surface: 0xFFFFFF, text: 0x1C1A17, accent: 0xC2410C);

      final AppDatabase first = openAppDatabase(path);
      final Settings w =
          Settings(SqliteSettingsStore(first), clock: () => fixedNow);
      await w.write(SettingsKeys.theme, ThemeChoice.auto);
      await w.write(SettingsKeys.themeSchedule, schedule);
      await w.write(SettingsKeys.customTheme, colors);
      await first.close();

      final AppDatabase second = openAppDatabase(path);
      final SqliteSettingsStore store = SqliteSettingsStore(second);
      final Settings r = Settings(store, clock: () => fixedNow);
      expect(await r.read(SettingsKeys.theme), ThemeChoice.auto);
      expect(await r.read(SettingsKeys.themeSchedule), schedule);
      expect(await r.read(SettingsKeys.customTheme), colors);
      expect((await store.read('ui.customTheme'))!.value,
          '{"bg":"#F5F2EA","surface":"#FFFFFF","text":"#1C1A17",'
          '"accent":"#C2410C"}');

      await r.write(SettingsKeys.customTheme, const NoCustomTheme());
      expect((await store.read('ui.customTheme'))!.value, 'null');
      expect(await r.read(SettingsKeys.customTheme), const NoCustomTheme());
      await second.close();
    });
  });
}
