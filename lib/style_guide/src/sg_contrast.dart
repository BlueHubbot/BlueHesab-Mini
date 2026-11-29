// Contrast numbers of the Style Guide (T-010; SG-05, VT-02, AX-06).
//
// SG-05: the ratios are computed from the generated colours with the WCAG
// formula of `contrast_guard.dart`, never typed by hand. The pair sets mirror
// `contrast.groups` and `contrast.surfaces` of `design_tokens.json`;
// `test/style_guide/sg_contrast_test.dart` checks the mirror against the file
// (ids, thresholds, members, counts and minima per theme).

import 'dart:ui' show Color;

import 'package:bluehesab_mini/design/tokens/contrast_guard.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';

import 'sg_color_table.dart';

/// `contrast.surfaces`: text surfaces per theme (Clay without `background`,
/// SE-13).
const Map<String, List<String>> sgTextSurfaces = <String, List<String>>{
  'ivory': <String>['background', 'surface', 'surface-raised'],
  'plum': <String>['background', 'surface', 'surface-raised'],
  'clay': <String>['surface', 'surface-raised'],
  'glow': <String>['background', 'surface', 'surface-raised'],
};

const List<String> _fillText = <String>[
  'primary-text',
  'accent-health',
  'accent-tasks',
  'accent-car',
  'success',
  'warning',
  'danger',
  'info',
];

const List<String> _fills = <String>[
  'primary',
  'accent-health',
  'accent-tasks',
  'accent-car',
  'success',
  'warning',
  'danger',
  'info',
];

const List<String> _subtles = <String>[
  'primary-subtle',
  'accent-health-subtle',
  'accent-tasks-subtle',
  'accent-car-subtle',
  'success-subtle',
  'warning-subtle',
  'danger-subtle',
  'info-subtle',
];

const List<String> _fillStates = <String>[
  'primary',
  'primary-hover',
  'primary-pressed',
  'accent-health',
  'accent-health-hover',
  'accent-health-pressed',
  'accent-tasks',
  'accent-tasks-hover',
  'accent-tasks-pressed',
  'accent-car',
  'accent-car-hover',
  'accent-car-pressed',
  'success',
  'success-hover',
  'success-pressed',
  'warning',
  'warning-hover',
  'warning-pressed',
  'danger',
  'danger-hover',
  'danger-pressed',
  'info',
  'info-hover',
  'info-pressed',
];

/// One set of a contrast group.
final class SgContrastSet {
  /// Creates a set. [bg] null means the theme's text surfaces.
  const SgContrastSet(this.group, this.threshold, this.fg, this.bg,
      {this.zip = false});

  /// Group id (VTG-01…VTG-10).
  final String group;

  /// Minimum ratio of every pair (set threshold, else group threshold).
  final double threshold;

  /// Foreground token names.
  final List<String> fg;

  /// Background token names, or null for [sgTextSurfaces].
  final List<String>? bg;

  /// `zip` pairs fg[i] with bg[i]; otherwise every fg with every bg.
  final bool zip;

  /// The (fg, bg) pairs of this set in [theme].
  List<(String, String)> pairs(String theme) {
    final List<String> b = bg ?? sgTextSurfaces[theme]!;
    if (zip) {
      return <(String, String)>[
        for (int i = 0; i < fg.length; i++) (fg[i], b[i]),
      ];
    }
    return <(String, String)>[
      for (final String f in fg)
        for (final String s in b) (f, s),
    ];
  }
}

/// Every set of `contrast.groups`, in file order (= rows of table A-4-a).
const List<SgContrastSet> sgContrastSets = <SgContrastSet>[
  SgContrastSet('VTG-01', 4.5, <String>['text-primary'], null),
  SgContrastSet('VTG-01', 4.5, <String>['text-secondary'], null),
  SgContrastSet(
      'VTG-01', 4.5, <String>['on-background-text'], <String>['background']),
  SgContrastSet('VTG-01', 3, <String>['on-background-text-secondary'],
      <String>['background']),
  SgContrastSet('VTG-02', 4.5, _fillText, null),
  SgContrastSet('VTG-03', 4.5, <String>['on-fill'], _fillStates),
  SgContrastSet('VTG-04', 4.5, _fillText, _subtles, zip: true),
  SgContrastSet('VTG-04', 4.5, <String>['text-primary'], _subtles),
  SgContrastSet(
      'VTG-05', 4.5, <String>['inverse-text'], <String>['inverse-surface']),
  SgContrastSet('VTG-06', 3, <String>['border-strong'], null),
  SgContrastSet('VTG-07', 3,
      <String>['primary', 'accent-health', 'accent-tasks', 'accent-car'],
      <String>['ring-track']),
  SgContrastSet('VTG-08', 3, _fills, null),
  SgContrastSet('VTG-09', 3, <String>['focus-ring'], null),
  SgContrastSet('VTG-10', 3.3,
      <String>['primary', 'text-secondary', 'border-strong'],
      <String>['surface']),
];

/// Result of one set in one theme.
final class SgContrastResult {
  /// Creates a result.
  const SgContrastResult(this.set, this.pairs, this.min, this.failing);

  /// The evaluated set.
  final SgContrastSet set;

  /// Number of pairs.
  final int pairs;

  /// Lowest ratio of the set.
  final double min;

  /// Pairs under the threshold (0 on a sound token file).
  final int failing;
}

/// Evaluates [set] on the generated colours of [theme].
SgContrastResult sgEvaluate(SgContrastSet set, String theme) {
  final Map<String, int> rgb = sgColorTable(DesignTokens.colorsByTheme[theme]!)
      .map((String k, Color v) => MapEntry<String, int>(k, sgRgb(v)));
  final List<(String, String)> pairs = set.pairs(theme);
  double min = double.infinity;
  int failing = 0;
  for (final (String f, String b) in pairs) {
    final double r = contrastRatioRgb(rgb[f]!, rgb[b]!);
    if (r < min) {
      min = r;
    }
    if (r < set.threshold) {
      failing++;
    }
  }
  return SgContrastResult(set, pairs.length, min, failing);
}

/// [r] with two decimals, half up (the rounding of table A-4-a).
String sgRatioText(double r) => ((r * 100).round() / 100).toStringAsFixed(2);
