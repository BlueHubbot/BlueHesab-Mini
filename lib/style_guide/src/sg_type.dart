// Text style from a type-role token (T-010; TY-02, NM-04).
//
// Uses the generated type-role styles of design_tokens.g.dart
// (`TokenTextRole.style`, MC-07; ESC-010 → ADVISOR_REPLY-010, T-051). This
// helper only adds the colour (MC-03: colour at use) and keeps the page's
// existing call sites.

import 'dart:ui' as ui;

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/painting.dart';

/// Style of [role] in [color]; [tabular] adds tabular figures (NM-04).
TextStyle sgText(TokenTextRole role, ui.Color color, {bool tabular = false}) =>
    (tabular ? role.tabularStyle : role.style).copyWith(color: color);
