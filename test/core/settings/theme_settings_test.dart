// T-069: theme settings keys (DATA_MODEL §6 "Theme keys"; ADR-UI-011 §1–§3;
// ADVISOR_REPLY-017). Defaults, round trips and stored JSON shapes, negative
// controls (invalid rows read as the default and stay unchanged), and the
// effective theme with a fake contrast port and with the real adapter over
// T-012's `guardContrast` (VT-02).

import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/core/settings/theme_settings.dart';
import 'package:bluehesab_mini/design/theme/custom_theme_contrast.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime fixedNow = DateTime.utc(2026, 12, 11, 5);

Settings settingsOver(InMemorySettingsStore store) =>
    Settings(store, clock: () => fixedNow);

/// Synthetic colours (not from any theme file).
const int white = 0xFFFFFF;
const int nearWhite = 0xF5F2EA;
const int black = 0x000000;
const int darkInk = 0x1C1A17;
const int midGrey = 0x9A9A9A; // about 2.8:1 on white: fails 4.5:1
const int accentRed = 0xC2410C;

/// Fake port: readable unless the pair is listed as failing.
final class FakeContrast implements TextContrastCheck {
  FakeContrast([this.failing = const <(int, int)>{}]);

  final Set<(int, int)> failing;
  final List<(int, int)> calls = <(int, int)>[];

  @override
  bool isReadableText(int textRgb, int backgroundRgb) {
    calls.add((textRgb, backgroundRgb));
    return !failing.contains((textRgb, backgroundRgb));
  }
}

DateTime at(int hour, int minute) => DateTime(2026, 12, 11, hour, minute);

final CustomThemeColors readable = CustomThemeColors(
    bg: nearWhite, surface: white, text: darkInk, accent: accentRed);

void main() {
  group('defaults when the row is missing (DATA_MODEL §6)', () {
    final Settings s = settingsOver(InMemorySettingsStore());

    test('ui.theme = ivory', () async {
      expect(SettingsKeys.theme.key, 'ui.theme');
      expect(await s.read(SettingsKeys.theme), ThemeChoice.ivory);
    });

    test('ui.themeSchedule = 06:00 ivory, 11:00 clay, 17:00 plum, 21:00 glow '
        '(ADR-UI-011 §2)', () async {
      expect(SettingsKeys.themeSchedule.key, 'ui.themeSchedule');
      final ThemeSchedule d = await s.read(SettingsKeys.themeSchedule);
      expect(d.slots.map((ThemeSlot e) => e.toString()).toList(), <String>[
        'ThemeSlot(06:00 ivory)',
        'ThemeSlot(11:00 clay)',
        'ThemeSlot(17:00 plum)',
        'ThemeSlot(21:00 glow)',
      ]);
    });

    test('ui.customTheme = none', () async {
      expect(SettingsKeys.customTheme.key, 'ui.customTheme');
      expect(await s.read(SettingsKeys.customTheme), const NoCustomTheme());
    });
  });

  group('round trip and stored JSON shape', () {
    test('every ThemeChoice, stored as its name', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final Settings s = settingsOver(store);
      for (final ThemeChoice v in ThemeChoice.values) {
        await s.write(SettingsKeys.theme, v);
        expect(await s.read(SettingsKeys.theme), v);
        expect((await store.read('ui.theme'))!.value, '"${v.name}"');
      }
    });

    test('a non-default schedule', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final Settings s = settingsOver(store);
      final ThemeSchedule mine = ThemeSchedule.tryCreate(<ThemeSlot>[
        ThemeSlot(0, NamedTheme.glow),
        ThemeSlot(7 * 60 + 30, NamedTheme.plum),
        ThemeSlot(23 * 60 + 59, NamedTheme.clay),
      ])!;
      await s.write(SettingsKeys.themeSchedule, mine);
      expect(await s.read(SettingsKeys.themeSchedule), mine);
      expect((await store.read('ui.themeSchedule'))!.value,
          '[{"from":"00:00","theme":"glow"},{"from":"07:30","theme":"plum"},'
          '{"from":"23:59","theme":"clay"}]');
    });

    test('a custom theme, stored upper case', () async {
      final InMemorySettingsStore store = InMemorySettingsStore();
      final Settings s = settingsOver(store);
      await s.write(SettingsKeys.customTheme, readable);
      expect(await s.read(SettingsKeys.customTheme), readable);
      expect((await store.read('ui.customTheme'))!.value,
          '{"bg":"#F5F2EA","surface":"#FFFFFF","text":"#1C1A17",'
          '"accent":"#C2410C"}');
    });

    test('lower-case hex reads; "none" is stored as JSON null', () async {
      final InMemorySettingsStore store =
          InMemorySettingsStore(const <SettingRow>[
        SettingRow('ui.customTheme',
            '{"bg":"#f5f2ea","surface":"#ffffff","text":"#1c1a17","accent":"#c2410c"}',
            'x'),
      ]);
      final Settings s = settingsOver(store);
      expect(await s.read(SettingsKeys.customTheme), readable);
      await s.write(SettingsKeys.customTheme, const NoCustomTheme());
      expect((await store.read('ui.customTheme'))!.value, 'null');
      expect(await s.read(SettingsKeys.customTheme), const NoCustomTheme());
    });
  });

  group('negative controls: invalid rows read as the default, unchanged', () {
    const String okSlot = '{"from":"06:00","theme":"ivory"}';
    final Map<String, String> badSchedules = <String, String>{
      'unsorted': '[{"from":"11:00","theme":"clay"},$okSlot]',
      'duplicate from': '[$okSlot,{"from":"06:00","theme":"clay"}]',
      'empty': '[]',
      'auto inside': '[$okSlot,{"from":"12:00","theme":"auto"}]',
      'custom inside': '[$okSlot,{"from":"12:00","theme":"custom"}]',
      'one-digit hour': '[{"from":"6:00","theme":"ivory"}]',
      'hour 24': '[{"from":"24:00","theme":"ivory"}]',
      'minute 60': '[{"from":"12:60","theme":"ivory"}]',
      'extra field': '[{"from":"06:00","theme":"ivory","x":1}]',
      'not an array': '{"from":"06:00","theme":"ivory"}',
      'not JSON': '06:00 ivory',
    };
    for (final MapEntry<String, String> e in badSchedules.entries) {
      test('ui.themeSchedule: ${e.key}', () async {
        final SettingRow row = SettingRow('ui.themeSchedule', e.value, 'x');
        final InMemorySettingsStore store =
            InMemorySettingsStore(<SettingRow>[row]);
        expect(await settingsOver(store).read(SettingsKeys.themeSchedule),
            ThemeSchedule.defaults);
        expect(await store.readAll(), <SettingRow>[row]);
      });
    }

    final Map<String, String> badCustom = <String, String>{
      'missing role':
          '{"bg":"#F5F2EA","surface":"#FFFFFF","text":"#1C1A17"}',
      'extra role': '{"bg":"#F5F2EA","surface":"#FFFFFF","text":"#1C1A17",'
          '"accent":"#C2410C","ink":"#000000"}',
      '3-digit hex': '{"bg":"#FFF","surface":"#FFFFFF","text":"#1C1A17",'
          '"accent":"#C2410C"}',
      '8-digit hex': '{"bg":"#FFF5F2EA","surface":"#FFFFFF",'
          '"text":"#1C1A17","accent":"#C2410C"}',
      'no hash': '{"bg":"F5F2EA","surface":"#FFFFFF","text":"#1C1A17",'
          '"accent":"#C2410C"}',
      'not an object': '["#F5F2EA","#FFFFFF","#1C1A17","#C2410C"]',
      'not JSON': '#F5F2EA',
    };
    for (final MapEntry<String, String> e in badCustom.entries) {
      test('ui.customTheme: ${e.key}', () async {
        final SettingRow row = SettingRow('ui.customTheme', e.value, 'x');
        final InMemorySettingsStore store =
            InMemorySettingsStore(<SettingRow>[row]);
        expect(await settingsOver(store).read(SettingsKeys.customTheme),
            const NoCustomTheme());
        expect(await store.readAll(), <SettingRow>[row]);
      });
    }

    for (final String old in <String>['light', 'dark', 'system']) {
      test('ui.theme = $old from an old backup reads as ivory', () async {
        final SettingRow row = SettingRow('ui.theme', '"$old"', 'x');
        final InMemorySettingsStore store =
            InMemorySettingsStore(<SettingRow>[row]);
        final Settings s = settingsOver(store);
        expect(await s.read(SettingsKeys.theme), ThemeChoice.ivory);
        expect(await ThemeSettings(s, FakeContrast()).effectiveAt(at(12, 0)),
            ThemeSettings.fallback);
        expect(await store.readAll(), <SettingRow>[row]);
      });
    }
  });

  group('effective theme (ADR-UI-011 §1–§3)', () {
    Future<EffectiveTheme> effective(List<SettingRow> rows, DateTime when,
            [TextContrastCheck? check]) =>
        ThemeSettings(settingsOver(InMemorySettingsStore(rows)),
                check ?? FakeContrast())
            .effectiveAt(when);

    test('a named choice is used as is', () async {
      for (final NamedTheme t in NamedTheme.values) {
        expect(
            await effective(
                <SettingRow>[SettingRow('ui.theme', '"${t.name}"', 'x')],
                at(3, 0)),
            NamedEffectiveTheme(t));
      }
    });

    test('auto follows the default schedule at the slot boundaries', () async {
      const List<SettingRow> rows = <SettingRow>[
        SettingRow('ui.theme', '"auto"', 'x'),
      ];
      final Map<DateTime, NamedTheme> expected = <DateTime, NamedTheme>{
        at(5, 59): NamedTheme.glow, // before the first slot: wraps
        at(0, 0): NamedTheme.glow,
        at(6, 0): NamedTheme.ivory,
        at(10, 59): NamedTheme.ivory,
        at(11, 0): NamedTheme.clay,
        at(16, 59): NamedTheme.clay,
        at(17, 0): NamedTheme.plum,
        at(21, 0): NamedTheme.glow,
        at(23, 59): NamedTheme.glow,
      };
      for (final MapEntry<DateTime, NamedTheme> e in expected.entries) {
        expect(await effective(rows, e.key), NamedEffectiveTheme(e.value),
            reason: '${e.key}');
      }
    });

    test('auto follows a stored schedule', () async {
      const List<SettingRow> rows = <SettingRow>[
        SettingRow('ui.theme', '"auto"', 'x'),
        SettingRow('ui.themeSchedule',
            '[{"from":"08:00","theme":"plum"},{"from":"20:00","theme":"clay"}]',
            'x'),
      ];
      expect(await effective(rows, at(7, 59)),
          const NamedEffectiveTheme(NamedTheme.clay));
      expect(await effective(rows, at(8, 0)),
          const NamedEffectiveTheme(NamedTheme.plum));
      expect(await effective(rows, at(20, 0)),
          const NamedEffectiveTheme(NamedTheme.clay));
    });

    test('custom with readable text is used; both text surfaces checked',
        () async {
      final FakeContrast fake = FakeContrast();
      const List<SettingRow> rows = <SettingRow>[
        SettingRow('ui.theme', '"custom"', 'x'),
        SettingRow('ui.customTheme',
            '{"bg":"#F5F2EA","surface":"#FFFFFF","text":"#1C1A17","accent":"#C2410C"}',
            'x'),
      ];
      expect(await effective(rows, at(12, 0), fake),
          CustomEffectiveTheme(readable));
      expect(fake.calls, <(int, int)>[(darkInk, nearWhite), (darkInk, white)]);
    });

    test('custom failing on bg or on surface → ivory, row kept', () async {
      for (final (int, int) bad in <(int, int)>[
        (darkInk, nearWhite),
        (darkInk, white),
      ]) {
        const SettingRow custom = SettingRow(
            'ui.customTheme',
            '{"bg":"#F5F2EA","surface":"#FFFFFF","text":"#1C1A17",'
                '"accent":"#C2410C"}',
            'x');
        final InMemorySettingsStore store = InMemorySettingsStore(
            const <SettingRow>[SettingRow('ui.theme', '"custom"', 'x'), custom]);
        final ThemeSettings ts = ThemeSettings(
            settingsOver(store), FakeContrast(<(int, int)>{bad}));
        expect(await ts.effectiveAt(at(12, 0)), ThemeSettings.fallback,
            reason: '$bad');
        expect(await store.read('ui.customTheme'), custom);
      }
    });

    test('custom with no stored colours or an unparseable row → ivory',
        () async {
      expect(
          await effective(<SettingRow>[
            const SettingRow('ui.theme', '"custom"', 'x'),
          ], at(12, 0)),
          ThemeSettings.fallback);
      expect(
          await effective(<SettingRow>[
            const SettingRow('ui.theme', '"custom"', 'x'),
            const SettingRow('ui.customTheme', '{"bg":"#FFF"}', 'x'),
          ], at(12, 0)),
          ThemeSettings.fallback);
    });

    test('real adapter (guardContrast, 4.5:1): one passing, one failing pair',
        () async {
      const GuardTextContrastCheck guard = GuardTextContrastCheck();
      expect(guard.isReadableText(black, white), isTrue);
      expect(guard.isReadableText(midGrey, white), isFalse);

      final InMemorySettingsStore store = InMemorySettingsStore(
          const <SettingRow>[SettingRow('ui.theme', '"custom"', 'x')]);
      final Settings s = settingsOver(store);
      final ThemeSettings ts = ThemeSettings(s, guard);

      await s.write(SettingsKeys.customTheme, readable);
      expect(await ts.effectiveAt(at(12, 0)), CustomEffectiveTheme(readable));

      final CustomThemeColors unreadable = CustomThemeColors(
          bg: white, surface: white, text: midGrey, accent: accentRed);
      await s.write(SettingsKeys.customTheme, unreadable);
      expect(await ts.effectiveAt(at(12, 0)), ThemeSettings.fallback);
      expect(await s.read(SettingsKeys.customTheme), unreadable);
    });
  });

  test('ThemeSchedule.tryCreate rejects empty, unsorted and duplicate', () {
    expect(ThemeSchedule.tryCreate(<ThemeSlot>[]), isNull);
    expect(
        ThemeSchedule.tryCreate(<ThemeSlot>[
          ThemeSlot(60, NamedTheme.clay),
          ThemeSlot(0, NamedTheme.ivory),
        ]),
        isNull);
    expect(
        ThemeSchedule.tryCreate(<ThemeSlot>[
          ThemeSlot(60, NamedTheme.clay),
          ThemeSlot(60, NamedTheme.ivory),
        ]),
        isNull);
    expect(() => ThemeSlot(24 * 60, NamedTheme.glow), throwsArgumentError);
  });
}
