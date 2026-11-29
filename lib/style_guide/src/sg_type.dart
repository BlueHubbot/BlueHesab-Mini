// Text style from a type-role token (T-010; TY-02, NM-04).
//
// TEMP until the generated type-role styles exist (table 11-2-a MC-07 names
// "the generated type-role file" as the only place that builds a text style
// with a size; the generator does not emit one yet). Until then this single
// helper turns a `TokenTextRole` from `design_tokens.g.dart` into a style, so
// no size on this page is a literal. Recorded in ESC-010.

import 'dart:ui' as ui;

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/painting.dart';

/// Style of [role] in [color]; [tabular] adds tabular figures (NM-04).
TextStyle sgText(TokenTextRole role, ui.Color color, {bool tabular = false}) =>
    const TextStyle().copyWith(
      fontSize: role.size,
      fontWeight: role.weight,
      height: role.line / role.size,
      letterSpacing: DesignTokens.letterSpacing,
      color: color,
      fontFeatures:
          tabular ? const <ui.FontFeature>[ui.FontFeature.tabularFigures()] : null,
    );
