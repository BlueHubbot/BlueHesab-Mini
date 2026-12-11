// T-069: the theme in effect (ADR-UI-011 §1–§3; DATA_MODEL §6 "Theme keys";
// ADVISOR_REPLY-017).
//
// T-013 asks this use case which theme to paint; it never reads the rows
// itself (AGENTS.md: UI only through use-case interfaces). Deferring an
// `auto` switch while a sheet or form is open (ADR-UI-011 §2) is UI work and
// stays in T-013.

import 'settings.dart';
import 'settings_keys.dart';
import 'theme_setting_types.dart';

/// The theme to paint.
sealed class EffectiveTheme {
  const EffectiveTheme();
}

/// One of the four shipped themes.
final class NamedEffectiveTheme extends EffectiveTheme {
  const NamedEffectiveTheme(this.theme);

  final NamedTheme theme;

  @override
  bool operator ==(Object other) =>
      other is NamedEffectiveTheme && other.theme == theme;

  @override
  int get hashCode => theme.hashCode;

  @override
  String toString() => 'NamedEffectiveTheme(${theme.name})';
}

/// The user's custom theme; its four colours passed the contrast check.
final class CustomEffectiveTheme extends EffectiveTheme {
  const CustomEffectiveTheme(this.colors);

  final CustomThemeColors colors;

  @override
  bool operator ==(Object other) =>
      other is CustomEffectiveTheme && other.colors == colors;

  @override
  int get hashCode => colors.hashCode;

  @override
  String toString() => 'CustomEffectiveTheme($colors)';
}

/// Resolves `ui.theme`, `ui.themeSchedule` and `ui.customTheme` into the
/// theme in effect. Reading never changes or deletes a row (DATA_MODEL §6).
final class ThemeSettings {
  ThemeSettings(this._settings, this._contrast);

  final Settings _settings;
  final TextContrastCheck _contrast;

  /// The fallback for an unusable custom theme (DATA_MODEL §6:
  /// "behaves as `ivory`").
  static const EffectiveTheme fallback = NamedEffectiveTheme(NamedTheme.ivory);

  /// The theme in effect at the local time [localNow].
  Future<EffectiveTheme> effectiveAt(DateTime localNow) async {
    final ThemeChoice choice = await _settings.read(SettingsKeys.theme);
    switch (choice) {
      case ThemeChoice.ivory:
        return const NamedEffectiveTheme(NamedTheme.ivory);
      case ThemeChoice.plum:
        return const NamedEffectiveTheme(NamedTheme.plum);
      case ThemeChoice.clay:
        return const NamedEffectiveTheme(NamedTheme.clay);
      case ThemeChoice.glow:
        return const NamedEffectiveTheme(NamedTheme.glow);
      case ThemeChoice.auto:
        final ThemeSchedule schedule =
            await _settings.read(SettingsKeys.themeSchedule);
        return NamedEffectiveTheme(
            schedule.themeAt(localNow.hour * 60 + localNow.minute));
      case ThemeChoice.custom:
        final StoredCustomTheme stored =
            await _settings.read(SettingsKeys.customTheme);
        return switch (stored) {
          final CustomThemeColors c when isReadable(c) =>
            CustomEffectiveTheme(c),
          _ => fallback,
        };
    }
  }

  /// Whether the custom [colors] may be used (ADR-UI-011 §3, VT-02): `text`
  /// is readable on `bg` and on `surface`, the two picked roles that carry
  /// text.
  bool isReadable(CustomThemeColors colors) =>
      _contrast.isReadableText(colors.text, colors.bg) &&
      _contrast.isReadableText(colors.text, colors.surface);
}
