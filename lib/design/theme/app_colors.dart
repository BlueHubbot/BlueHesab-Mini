// T-057: `context.colors`, the only way UI code reads a colour (TK-03,
// MC-03). ADR-0002 chose Flutter, so TK-03 takes its `ThemeExtension`
// branch: the generated `TokenColors` of the active theme ride on ThemeData.
//
// This file is only the reading side. The ThemeData file (its name is set by
// ADR-UI-007, MC-03), theme selection, the automatic schedule and the custom
// theme belong to T-013 (ADR-UI-011).

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/material.dart';

/// The active theme's colour tokens as a [ThemeExtension] (TK-03).
class AppColors extends ThemeExtension<AppColors> {
  /// Wraps one theme's generated colours, e.g. `DesignTokens.colorsIvory`.
  const AppColors(this.tokens);

  /// The colour tokens of the active theme.
  final TokenColors tokens;

  @override
  AppColors copyWith({TokenColors? tokens}) => AppColors(tokens ?? this.tokens);

  /// Themes are swapped, never blended: a blended colour pair has no
  /// contrast record (CM-09), so the switch happens at the midpoint.
  @override
  AppColors lerp(covariant AppColors? other, double t) =>
      (other == null || t < 0.5) ? this : other;
}

/// `context.colors` (TK-03).
extension AppColorsContext on BuildContext {
  /// The colour tokens of the nearest theme; throws when the ThemeData has
  /// no [AppColors], so a missing theme never falls back to raw colours.
  TokenColors get colors {
    final AppColors? c = Theme.of(this).extension<AppColors>();
    if (c == null) {
      throw FlutterError(
          'context.colors: the ThemeData has no AppColors extension (TK-03).');
    }
    return c.tokens;
  }
}
