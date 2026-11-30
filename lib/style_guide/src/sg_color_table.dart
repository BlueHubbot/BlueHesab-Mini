// Colour tokens by name for the Style Guide swatches (T-010; SG-05, AXT-02).
//
// The generated file exposes the colours as fields; the page needs them by
// token name in file order. `test/style_guide/sg_color_table_test.dart`
// compares this table with `design/tokens/design_tokens.json` (names, order
// and every hex in every theme), so it cannot drift from the token file.

import 'dart:ui' show Color;

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';

/// Token name → colour of one theme, in the order of `color.<theme>`.
Map<String, Color> sgColorTable(TokenColors c) => <String, Color>{
      'background': c.background,
      'surface': c.surface,
      'surface-raised': c.surfaceRaised,
      'border': c.border,
      'border-strong': c.borderStrong,
      'text-primary': c.textPrimary,
      'text-secondary': c.textSecondary,
      'text-disabled': c.textDisabled,
      'primary-text': c.primaryText,
      'on-background-text': c.onBackgroundText,
      'on-background-text-secondary': c.onBackgroundTextSecondary,
      'on-fill': c.onFill,
      'ring-track': c.ringTrack,
      'focus-ring': c.focusRing,
      'inverse-surface': c.inverseSurface,
      'inverse-text': c.inverseText,
      'scrim': c.scrim,
      'primary': c.primary,
      'primary-hover': c.primaryHover,
      'primary-pressed': c.primaryPressed,
      'accent-health': c.accentHealth,
      'accent-health-hover': c.accentHealthHover,
      'accent-health-pressed': c.accentHealthPressed,
      'accent-tasks': c.accentTasks,
      'accent-tasks-hover': c.accentTasksHover,
      'accent-tasks-pressed': c.accentTasksPressed,
      'accent-car': c.accentCar,
      'accent-car-hover': c.accentCarHover,
      'accent-car-pressed': c.accentCarPressed,
      'success': c.success,
      'success-hover': c.successHover,
      'success-pressed': c.successPressed,
      'warning': c.warning,
      'warning-hover': c.warningHover,
      'warning-pressed': c.warningPressed,
      'danger': c.danger,
      'danger-hover': c.dangerHover,
      'danger-pressed': c.dangerPressed,
      'info': c.info,
      'info-hover': c.infoHover,
      'info-pressed': c.infoPressed,
      'primary-subtle': c.primarySubtle,
      'accent-health-subtle': c.accentHealthSubtle,
      'accent-tasks-subtle': c.accentTasksSubtle,
      'accent-car-subtle': c.accentCarSubtle,
      'success-subtle': c.successSubtle,
      'warning-subtle': c.warningSubtle,
      'danger-subtle': c.dangerSubtle,
      'info-subtle': c.infoSubtle,
    };

/// `#RRGGBB` of [c] (upper case, alpha dropped), as written in the token file.
String sgHex(Color c) {
  final String argb = c.toARGB32().toRadixString(16).padLeft(8, '0');
  return '#${argb.substring(2).toUpperCase()}';
}

/// [c] as a 24-bit RGB int, the input of `contrast_guard.dart`.
int sgRgb(Color c) => int.parse(sgHex(c).substring(1), radix: 16);
