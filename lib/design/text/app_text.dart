// `context.text.<token>`: the only way UI code reads a text style (TY-02).
//
// The styles come from the generated type roles of design_tokens.g.dart
// (`TokenTextRole.style`, MC-07; ESC-010 → ADVISOR_REPLY-010 Decision A).
// They carry size, weight, line height and letter spacing only: colour is
// added at use with `.copyWith(color: …)` from the theme colours (MC-03), and
// the font family is set once in ThemeData, never here.

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

/// The type roles of table 3-1, one getter per token (TY-02).
final class AppText {
  const AppText._(this._tabular);

  final bool _tabular;

  /// The same roles with tabular figures, for amounts and numbers (NM-04):
  /// `context.text.tabular.body`.
  AppText get tabular => const AppText._(true);

  TextStyle _of(TokenTextRole role) =>
      _tabular ? role.tabularStyle : role.style;

  /// Token `text-caption`.
  TextStyle get caption => _of(DesignTokens.textCaption);

  /// Token `text-body-sm`.
  TextStyle get bodySm => _of(DesignTokens.textBodySm);

  /// Token `text-body`.
  TextStyle get body => _of(DesignTokens.textBody);

  /// Token `text-label`.
  TextStyle get label => _of(DesignTokens.textLabel);

  /// Token `text-title-sm`.
  TextStyle get titleSm => _of(DesignTokens.textTitleSm);

  /// Token `text-title`.
  TextStyle get title => _of(DesignTokens.textTitle);

  /// Token `text-heading`.
  TextStyle get heading => _of(DesignTokens.textHeading);

  /// Token `text-display`.
  TextStyle get display => _of(DesignTokens.textDisplay);
}

/// `context.text`: type-role styles for this context (TY-02).
extension AppTextContext on BuildContext {
  /// The type roles; text scaling is applied by `MediaQuery.textScaler`, not
  /// here.
  AppText get text => const AppText._(false);
}
