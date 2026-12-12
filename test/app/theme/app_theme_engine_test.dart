// T-013: the theme engine (ADR-UI-011 §1–§2; TK-03; DATA_MODEL §6).
// Four themes render through `context.colors`; `auto` at every default
// schedule border (fake clock); the minute check switches the painted theme;
// the switch waits while a bottom sheet, a dialog or a held form is open,
// with negative controls (no hold → at once).

import 'package:bluehesab_mini/app/theme/app_theme_builder.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/app/theme/theme_switch_observer.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/core/settings/theme_settings.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/theme/custom_theme_contrast.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A settable local clock.
final class FakeClock {
  DateTime now = DateTime(2026, 12, 12, 10, 59);

  void set(int hour, int minute) => now = DateTime(2026, 12, 12, hour, minute);

  DateTime call() => now;
}

final class Rig {
  Rig() {
    settings = Settings(InMemorySettingsStore(), clock: clock.call);
    controller = AppThemeController(
      ThemeSettings(settings, const GuardTextContrastCheck()),
      clock: clock.call,
    );
  }

  final FakeClock clock = FakeClock();
  late final Settings settings;
  late final AppThemeController controller;
}

Color? homeBackground;
Color? sheetBackground;

/// A small app on the engine; the home and the sheet record what they paint.
Widget app(AppThemeController c, {Widget? form}) => AppThemeBuilder(
      controller: c,
      builder: (BuildContext context, ThemeData theme) => MaterialApp(
        theme: theme,
        navigatorObservers: <NavigatorObserver>[ThemeSwitchObserver(c)],
        home: Builder(builder: (BuildContext context) {
          homeBackground = context.colors.background;
          return Column(children: <Widget>[
            ElevatedButton(
              key: const Key('open-sheet'),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (BuildContext context) {
                  sheetBackground = context.colors.background;
                  return SizedBox.expand(
                    child: TextButton(
                      key: const Key('close-sheet'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const SizedBox.shrink(),
                    ),
                  );
                },
              ),
              child: const SizedBox.shrink(),
            ),
            ElevatedButton(
              key: const Key('open-dialog'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (BuildContext context) => TextButton(
                  key: const Key('close-dialog'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const SizedBox.shrink(),
                ),
              ),
              child: const SizedBox.shrink(),
            ),
            if (form != null) form,
          ]);
        }),
      ),
    );

/// Advances the fake clock to [hour]:[minute] and lets the minute check run.
Future<void> tickTo(WidgetTester tester, Rig r, int hour, int minute) async {
  r.clock.set(hour, minute);
  await tester.pump(themeScheduleCheckInterval);
  await tester.pumpAndSettle(); // MaterialApp's theme swap (AppColors.lerp)
}

/// Unmounts the app, then disposes the engine.
Future<void> done(WidgetTester tester, Rig r) async {
  await tester.pumpWidget(const SizedBox.shrink());
  r.controller.dispose();
}

void main() {
  setUp(() {
    homeBackground = null;
    sheetBackground = null;
  });

  group('the four themes render (ADR-UI-011 §1, TK-03)', () {
    for (final NamedTheme t in NamedTheme.values) {
      testWidgets(t.name, (WidgetTester tester) async {
        final Rig r = Rig();
        await r.settings.write(SettingsKeys.theme, ThemeChoice.values.byName(t.name));
        await r.controller.refresh();
        await tester.pumpWidget(app(r.controller));
        final TokenColors expected = DesignTokens.colorsByTheme[t.name]!;
        expect(homeBackground, expected.background);
        final BuildContext ctx = tester.element(find.byKey(const Key('open-sheet')));
        expect(identical(ctx.colors, expected), isTrue);
        expect(Theme.of(ctx).brightness,
            (t == NamedTheme.plum || t == NamedTheme.glow)
                ? Brightness.dark
                : Brightness.light);
        await done(tester, r);
      });
    }
  });

  test('before the first refresh the engine paints Ivory', () {
    final Rig r = Rig();
    expect(r.controller.applied, const NamedEffectiveTheme(NamedTheme.ivory));
    r.controller.dispose();
  });

  group('auto at the default schedule borders (ADR-UI-011 §2, fake clock)', () {
    const List<(int, int, NamedTheme)> cases = <(int, int, NamedTheme)>[
      (0, 0, NamedTheme.glow),
      (5, 59, NamedTheme.glow),
      (6, 0, NamedTheme.ivory),
      (10, 59, NamedTheme.ivory),
      (11, 0, NamedTheme.clay),
      (16, 59, NamedTheme.clay),
      (17, 0, NamedTheme.plum),
      (20, 59, NamedTheme.plum),
      (21, 0, NamedTheme.glow),
      (23, 59, NamedTheme.glow),
    ];
    for (final (int h, int m, NamedTheme want) in cases) {
      test('${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} '
          '→ ${want.name}', () async {
        final Rig r = Rig();
        await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
        r.clock.set(h, m);
        await r.controller.refresh();
        expect(r.controller.applied, NamedEffectiveTheme(want));
        r.controller.dispose();
      });
    }
  });

  testWidgets('the minute check switches the painted theme at a border',
      (WidgetTester tester) async {
    final Rig r = Rig();
    await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
    await r.controller.refresh();
    await tester.pumpWidget(app(r.controller));
    expect(homeBackground, DesignTokens.colorsIvory.background);

    await tickTo(tester, r, 11, 0);
    expect(homeBackground, DesignTokens.colorsClay.background);
    await done(tester, r);
  });

  test('an unchanged theme notifies nobody', () async {
    final Rig r = Rig();
    int notified = 0;
    r.controller.addListener(() => notified++);
    await r.controller.refresh(); // ivory → ivory
    expect(notified, 0);
    await r.settings.write(SettingsKeys.theme, ThemeChoice.glow);
    await r.controller.refresh();
    expect(notified, 1);
    r.controller.dispose();
  });

  group('no switch while a sheet or form is open (ADR-UI-011 §2)', () {
    testWidgets('bottom sheet: deferred, applied after it closes',
        (WidgetTester tester) async {
      final Rig r = Rig();
      await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
      await r.controller.refresh();
      await tester.pumpWidget(app(r.controller));

      await tester.tap(find.byKey(const Key('open-sheet')));
      await tester.pumpAndSettle();
      expect(sheetBackground, DesignTokens.colorsIvory.background);
      expect(r.controller.isHeld, isTrue);

      await tickTo(tester, r, 11, 0);
      expect(r.controller.pending,
          const NamedEffectiveTheme(NamedTheme.clay));
      expect(r.controller.applied,
          const NamedEffectiveTheme(NamedTheme.ivory));
      expect(homeBackground, DesignTokens.colorsIvory.background);
      expect(sheetBackground, DesignTokens.colorsIvory.background);

      await tester.tap(find.byKey(const Key('close-sheet')));
      await tester.pumpAndSettle();
      expect(r.controller.isHeld, isFalse);
      expect(r.controller.applied,
          const NamedEffectiveTheme(NamedTheme.clay));
      expect(homeBackground, DesignTokens.colorsClay.background);
      await done(tester, r);
    });

    testWidgets('dialog: deferred, applied after it closes',
        (WidgetTester tester) async {
      final Rig r = Rig();
      await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
      r.clock.set(16, 59);
      await r.controller.refresh();
      await tester.pumpWidget(app(r.controller));
      expect(homeBackground, DesignTokens.colorsClay.background);

      await tester.tap(find.byKey(const Key('open-dialog')));
      await tester.pumpAndSettle();
      await tickTo(tester, r, 17, 0);
      expect(homeBackground, DesignTokens.colorsClay.background);
      expect(r.controller.pending,
          const NamedEffectiveTheme(NamedTheme.plum));

      await tester.tap(find.byKey(const Key('close-dialog')));
      await tester.pumpAndSettle();
      expect(homeBackground, DesignTokens.colorsPlum.background);
      await done(tester, r);
    });

    testWidgets('form wrapped in ThemeSwitchHold: deferred until it leaves',
        (WidgetTester tester) async {
      final Rig r = Rig();
      await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
      await r.controller.refresh();
      await tester.pumpWidget(app(r.controller,
          form: const ThemeSwitchHold(child: SizedBox.shrink())));
      expect(r.controller.isHeld, isTrue);

      await tickTo(tester, r, 11, 0);
      expect(homeBackground, DesignTokens.colorsIvory.background);

      await tester.pumpWidget(app(r.controller));
      await tester.pumpAndSettle();
      expect(r.controller.isHeld, isFalse);
      expect(homeBackground, DesignTokens.colorsClay.background);
      await done(tester, r);
    });

    testWidgets('negative control: with nothing open it applies at once',
        (WidgetTester tester) async {
      final Rig r = Rig();
      await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
      await r.controller.refresh();
      await tester.pumpWidget(app(r.controller));
      expect(r.controller.isHeld, isFalse);

      await tickTo(tester, r, 11, 0);
      expect(r.controller.pending, isNull);
      expect(homeBackground, DesignTokens.colorsClay.background);
      await done(tester, r);
    });
  });

  group('holds', () {
    test('two holds: only the last release applies; releasing twice is a no-op',
        () async {
      final Rig r = Rig();
      await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
      await r.controller.refresh();
      final ThemeHold a = r.controller.hold();
      final ThemeHold b = r.controller.hold();
      r.clock.set(11, 0);
      await r.controller.refresh();
      a.release();
      a.release();
      expect(r.controller.isHeld, isTrue);
      expect(r.controller.applied,
          const NamedEffectiveTheme(NamedTheme.ivory));
      b.release();
      expect(r.controller.isHeld, isFalse);
      expect(r.controller.applied,
          const NamedEffectiveTheme(NamedTheme.clay));
      r.controller.dispose();
    });

    test('a pending theme that is no longer due is dropped', () async {
      final Rig r = Rig();
      await r.settings.write(SettingsKeys.theme, ThemeChoice.auto);
      await r.controller.refresh();
      final ThemeHold h = r.controller.hold();
      r.clock.set(11, 0);
      await r.controller.refresh();
      expect(r.controller.pending, isNotNull);
      r.clock.set(10, 0); // the user moved the clock back
      await r.controller.refresh();
      expect(r.controller.pending, isNull);
      h.release();
      expect(r.controller.applied,
          const NamedEffectiveTheme(NamedTheme.ivory));
      r.controller.dispose();
    });
  });

  testWidgets('resuming the app re-checks the theme',
      (WidgetTester tester) async {
    final Rig r = Rig();
    await r.controller.refresh();
    await tester.pumpWidget(app(r.controller));
    expect(homeBackground, DesignTokens.colorsIvory.background);

    await r.settings.write(SettingsKeys.theme, ThemeChoice.glow);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(homeBackground, DesignTokens.colorsGlow.background);
    await done(tester, r);
  });
}
