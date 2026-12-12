// T-013: ThemeData per theme (ADR-UI-011 §1; TK-03; ESC-018 default).

import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/core/settings/theme_settings.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/theme/app_theme_data.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every named theme maps to its generated tokens', () {
    for (final NamedTheme t in NamedTheme.values) {
      expect(identical(namedThemeColors(t), DesignTokens.colorsByTheme[t.name]),
          isTrue,
          reason: t.name);
    }
  });

  test('brightness: Ivory and Clay light, Plum and Glow dark', () {
    expect(brightnessOf(DesignTokens.colorsIvory), Brightness.light);
    expect(brightnessOf(DesignTokens.colorsClay), Brightness.light);
    expect(brightnessOf(DesignTokens.colorsPlum), Brightness.dark);
    expect(brightnessOf(DesignTokens.colorsGlow), Brightness.dark);
  });

  test('ThemeData carries AppColors and brightness', () {
    final ThemeData d = appThemeData(DesignTokens.colorsGlow);
    expect(d.brightness, Brightness.dark);
    expect(identical(d.extension<AppColors>()!.tokens, DesignTokens.colorsGlow),
        isTrue);
  });

  test('ESC-018 default: a custom theme paints as Ivory', () {
    final CustomEffectiveTheme custom = CustomEffectiveTheme(CustomThemeColors(
        bg: 0xF5F2EA, surface: 0xFFFFFF, text: 0x1C1A17, accent: 0xC2410C));
    expect(identical(effectiveThemeColors(custom), DesignTokens.colorsIvory),
        isTrue);
    expect(
        identical(
            effectiveThemeColors(const NamedEffectiveTheme(NamedTheme.clay)),
            DesignTokens.colorsClay),
        isTrue);
  });
}
