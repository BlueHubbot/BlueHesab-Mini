// T-067: typed local settings (DATA_MODEL §5, §6; MN-02, NM-01, DT-02,
// DT-03, DD-01). Defaults, round trips, stored JSON scalars, negative
// controls (malformed or out-of-range rows read as the default and stay
// unchanged), unknown keys kept, `updated_at` from the injected clock.

import 'package:bluehesab_mini/core/format/date_formatter.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/settings/setting_key.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-12-10 08:30 in Dubai (UTC+4) = 04:30 UTC.
final DateTime fixedNow = DateTime.utc(2026, 12, 10, 4, 30);
const String fixedNowText = '2026-12-10T04:30:00.000Z';

Settings settingsOver(InMemorySettingsStore store) =>
    Settings(store, clock: () => fixedNow);

void main() {
  group('defaults when the row is missing (DATA_MODEL §6)', () {
    final Settings s = settingsOver(InMemorySettingsStore());

    test('ui.digitMode = auto (NM-01; DATA_MODEL §6, ADVISOR_REPLY-017)',
        () async {
      expect(SettingsKeys.digitMode.key, 'ui.digitMode');
      expect(await s.read(SettingsKeys.digitMode), DigitMode.auto);
    });

    test('ui.displayUnit = toman (MN-02)', () async {
      expect(SettingsKeys.displayUnit.key, 'ui.displayUnit');
      expect(await s.read(SettingsKeys.displayUnit), RialDisplayUnit.toman);
    });

    test('ui.calendar = jalali (DT-02)', () async {
      expect(SettingsKeys.calendar.key, 'ui.calendar');
      expect(await s.read(SettingsKeys.calendar), DisplayCalendar.jalali);
    });

    test('ui.weekStart = sat (DT-03)', () async {
      expect(SettingsKeys.weekStart.key, 'ui.weekStart');
      expect(await s.read(SettingsKeys.weekStart), WeekStart.sat);
    });

    test('app.defaultCurrency = IRR (DATA_MODEL §6, DD-01)', () async {
      expect(SettingsKeys.defaultCurrency.key, 'app.defaultCurrency');
      expect(await s.read(SettingsKeys.defaultCurrency), Currency.irr);
    });

    test('app.firstRunDone = false', () async {
      expect(SettingsKeys.firstRunDone.key, 'app.firstRunDone');
      expect(await s.read(SettingsKeys.firstRunDone), isFalse);
    });

    test('the catalogue has nine distinct keys, the three theme keys '
        'included (T-069)', () {
      final Set<String> keys =
          SettingsKeys.all.map((SettingKey<Object> k) => k.key).toSet();
      expect(keys, hasLength(9));
      expect(
          keys.containsAll(
              <String>['ui.theme', 'ui.themeSchedule', 'ui.customTheme']),
          isTrue);
    });
  });

  group('round trip and stored JSON scalar', () {
    test('every enum value of every enum key', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final Settings s = settingsOver(store);
      for (final DigitMode v in DigitMode.values) {
        await s.write(SettingsKeys.digitMode, v);
        expect(await s.read(SettingsKeys.digitMode), v);
        expect((await store.read('ui.digitMode'))!.value, '"${v.name}"');
      }
      for (final RialDisplayUnit v in RialDisplayUnit.values) {
        await s.write(SettingsKeys.displayUnit, v);
        expect(await s.read(SettingsKeys.displayUnit), v);
      }
      for (final DisplayCalendar v in DisplayCalendar.values) {
        await s.write(SettingsKeys.calendar, v);
        expect(await s.read(SettingsKeys.calendar), v);
      }
      for (final WeekStart v in WeekStart.values) {
        await s.write(SettingsKeys.weekStart, v);
        expect(await s.read(SettingsKeys.weekStart), v);
      }
    });

    test('stored values are the DATA_MODEL §6 names', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final Settings s = settingsOver(store);
      await s.write(SettingsKeys.displayUnit, RialDisplayUnit.rial);
      await s.write(SettingsKeys.calendar, DisplayCalendar.gregorian);
      await s.write(SettingsKeys.weekStart, WeekStart.mon);
      expect((await store.read('ui.displayUnit'))!.value, '"rial"');
      expect((await store.read('ui.calendar'))!.value, '"gregorian"');
      expect((await store.read('ui.weekStart'))!.value, '"mon"');
    });

    test('currency is stored as its DD-01 code', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final Settings s = settingsOver(store);
      for (final Currency c in Currency.values) {
        await s.write(SettingsKeys.defaultCurrency, c);
        expect(await s.read(SettingsKeys.defaultCurrency), c);
        expect((await store.read('app.defaultCurrency'))!.value, '"${c.code}"');
      }
      await s.write(SettingsKeys.defaultCurrency, Currency.tryLira);
      expect((await store.read('app.defaultCurrency'))!.value, '"TRY"');
    });

    test('bool is stored as a JSON boolean', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final Settings s = settingsOver(store);
      await s.write(SettingsKeys.firstRunDone, true);
      expect(await s.read(SettingsKeys.firstRunDone), isTrue);
      expect((await store.read('app.firstRunDone'))!.value, 'true');
    });
  });

  group('negative controls: invalid rows read as the default, unchanged', () {
    final List<SettingRow> bad = <SettingRow>[
      const SettingRow('ui.displayUnit', 'toman', 'x'), // not JSON
      const SettingRow('ui.calendar', '"persian"', 'x'), // unknown name
      const SettingRow('ui.weekStart', '1', 'x'), // wrong JSON type
      const SettingRow('ui.digitMode', '"Persian"', 'x'), // case differs
      const SettingRow('app.defaultCurrency', '"irr"', 'x'), // code case
      const SettingRow('app.firstRunDone', '"true"', 'x'), // string, not bool
    ];

    test('each bad row gives the default', () async {
      final InMemorySettingsStore store = InMemorySettingsStore(bad);
      final Settings s = settingsOver(store);
      expect(await s.read(SettingsKeys.displayUnit), RialDisplayUnit.toman);
      expect(await s.read(SettingsKeys.calendar), DisplayCalendar.jalali);
      expect(await s.read(SettingsKeys.weekStart), WeekStart.sat);
      expect(await s.read(SettingsKeys.digitMode), DigitMode.auto);
      expect(await s.read(SettingsKeys.defaultCurrency), Currency.irr);
      expect(await s.read(SettingsKeys.firstRunDone), isFalse);
      expect(await store.readAll(), bad);
    });

    test('control: the same keys with valid rows are read', () async {
      final Settings s = settingsOver(InMemorySettingsStore(const <SettingRow>[
        SettingRow('ui.displayUnit', '"rial"', 'x'),
        SettingRow('app.defaultCurrency', '"USD"', 'x'),
        SettingRow('app.firstRunDone', 'true', 'x'),
      ]));
      expect(await s.read(SettingsKeys.displayUnit), RialDisplayUnit.rial);
      expect(await s.read(SettingsKeys.defaultCurrency), Currency.usd);
      expect(await s.read(SettingsKeys.firstRunDone), isTrue);
    });
  });

  test('unknown keys are kept when known keys are written (DATA_MODEL §6)',
      () async {
    const SettingRow future = SettingRow('m.future.flag', '[1,2]', 'old');
    const SettingRow theme = SettingRow('ui.theme', '"plum"', 'old'); // known, not written
    final InMemorySettingsStore store =
        InMemorySettingsStore(const <SettingRow>[future, theme]);
    final Settings s = settingsOver(store);
    await s.write(SettingsKeys.calendar, DisplayCalendar.gregorian);
    await s.write(SettingsKeys.firstRunDone, true);
    final List<SettingRow> rows = await store.readAll();
    expect(rows, contains(future));
    expect(rows, contains(theme));
    expect(rows, hasLength(4));
  });

  test('updated_at is the clock in UTC ISO-8601', () async {
    final InMemorySettingsStore store = InMemorySettingsStore();
    final Settings local = Settings(store,
        clock: () => DateTime.fromMillisecondsSinceEpoch(
            fixedNow.millisecondsSinceEpoch));
    await local.write(SettingsKeys.weekStart, WeekStart.sun);
    expect((await store.read('ui.weekStart'))!.updatedAt, fixedNowText);
    expect(
        await store.read('ui.weekStart'),
        const SettingRow('ui.weekStart', '"sun"', fixedNowText));
  });
}
