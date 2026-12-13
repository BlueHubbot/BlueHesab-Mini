// T-075: the app shell — the theme engine on the app's settings store
// (ADR-UI-011 §1–§2, TK-03) around the right-to-left root.
//
// - No raw colors, sizes or durations (TK-13): colours come from the applied
//   theme's `ThemeData` (`appThemeData`).
// - No user-facing strings (CM-10): the page shows no text yet.
// - Font: platform default (`system`) until ADR-UI-003 is accepted.

import 'package:bluehesab_mini/app/theme/app_theme_builder.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/app/theme/theme_switch_observer.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/settings/theme_settings.dart';
import 'package:bluehesab_mini/design/theme/custom_theme_contrast.dart';
import 'package:flutter/material.dart';

/// Builds the theme engine on [store] and reads the theme in effect now, so
/// the first frame already paints the stored theme. [clock] gives the local
/// time (tests); default: now.
Future<AppThemeController> startThemeEngine(SettingsStore store,
    {DateTime Function()? clock}) async {
  final AppThemeController controller = AppThemeController(
    ThemeSettings(Settings(store, clock: clock), const GuardTextContrastCheck()),
    clock: clock,
  );
  await controller.refresh();
  return controller;
}

/// Root widget: the applied theme, sheets and dialogs holding it
/// (`ThemeSwitchObserver`), everything right-to-left.
class BlueHesabApp extends StatelessWidget {
  const BlueHesabApp({super.key, required this.themes});

  /// The theme engine; owned by `main`.
  final AppThemeController themes;

  @override
  Widget build(BuildContext context) => AppThemeBuilder(
        controller: themes,
        builder: (BuildContext context, ThemeData theme) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          navigatorObservers: <NavigatorObserver>[ThemeSwitchObserver(themes)],
          // Persian-first: everything below the app root is right-to-left.
          // Localization delegates arrive with the copy catalog (CM-10).
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const EmptyRtlPage(),
        ),
      );
}

/// The page shown until the home page exists (home packet).
class EmptyRtlPage extends StatelessWidget {
  const EmptyRtlPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SizedBox.expand(key: Key('empty-rtl-page')));
  }
}
