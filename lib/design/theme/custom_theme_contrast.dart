// T-069: the production adapter of the domain contrast port
// (ADVISOR_REPLY-017: the custom-theme check on read calls T-012's pure-Dart
// contrast guard through a domain interface, not a re-implementation).

import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/design/tokens/contrast_guard.dart';

/// [TextContrastCheck] over `guardContrast` (VT-02, ADR-UI-011 §3): normal
/// text, 4.5:1.
final class GuardTextContrastCheck implements TextContrastCheck {
  const GuardTextContrastCheck();

  @override
  bool isReadableText(int textRgb, int backgroundRgb) =>
      guardContrast(textRgb, backgroundRgb).passes;
}
