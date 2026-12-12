// T-013: the ThemeData of one theme (ADR-UI-011 §1; TK-03).
//
// Only `brightness` and the `AppColors` extension ride on it: UI reads
// colours through `context.colors` (TK-03), never through `colorScheme`
// (MC-03). The MC-03 "ThemeData file" is named by ADR-UI-007 (SE-18, not
// written yet); this file sets no `colorScheme` and holds no colour literal.

import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/core/settings/theme_settings.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/design/tokens/theme_derivation.dart';
import 'package:flutter/material.dart';

/// The generated colour tokens of a shipped theme (ADR-UI-011 §1).
TokenColors namedThemeColors(NamedTheme theme) => switch (theme) {
      NamedTheme.ivory => DesignTokens.colorsIvory,
      NamedTheme.plum => DesignTokens.colorsPlum,
      NamedTheme.clay => DesignTokens.colorsClay,
      NamedTheme.glow => DesignTokens.colorsGlow,
    };

/// The colour tokens to paint for [theme].
///
/// A custom theme («تم من», ADR-UI-011 §3) paints as Ivory until ESC-018
/// decides how its other roles are derived (AG-16: the DATA_MODEL §6
/// behaviour of an unusable custom theme). Nothing writes `ui.customTheme`
/// before the editor (T-071) exists.
TokenColors effectiveThemeColors(EffectiveTheme theme) => switch (theme) {
      NamedEffectiveTheme(theme: final NamedTheme named) =>
        namedThemeColors(named),
      CustomEffectiveTheme() => namedThemeColors(NamedTheme.ivory),
    };

/// The 24-bit RGB part of an ARGB value (the contrast guard takes RGB).
const int _rgbMask = (1 << 24) - 1;

/// Whether [colors] make a dark theme (same rule as the token derivation,
/// `isDarkSurface`, SE-13).
Brightness brightnessOf(TokenColors colors) =>
    isDarkSurface(colors.surface.toARGB32() & _rgbMask)
        ? Brightness.dark
        : Brightness.light;

/// The ThemeData of [colors]: brightness and `AppColors` only.
ThemeData appThemeData(TokenColors colors) => ThemeData(
      brightness: brightnessOf(colors),
      extensions: <ThemeExtension<dynamic>>[AppColors(colors)],
    );
