// T-076: the window classes of table 2-5 (Compact, Medium, Expanded, Large)
// from the window width, with their layout tokens. Every page-level rule
// that depends on the class (PG-02, HM-06, PH-02, PH-03) reads it from here,
// never from a raw breakpoint (TK-13).

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

/// A window class of table 2-5.
enum WindowClass {
  /// Phones in portrait.
  compact(DesignTokens.layoutCompact),

  /// Large phones in landscape, small tablets.
  medium(DesignTokens.layoutMedium),

  /// Tablets in landscape, small desktop windows.
  expanded(DesignTokens.layoutExpanded),

  /// Desktop windows.
  large(DesignTokens.layoutLarge);

  const WindowClass(this.layout);

  /// The layout tokens of this class (page padding, card gap, …).
  final TokenLayout layout;

  /// Whether the page title lives in `TopBar` and `PageHeader` is only a
  /// row (PG-02): Expanded and Large.
  bool get hasTopBar => this == expanded || this == large;

  /// The class of a window [width] wide (logical pixels).
  static WindowClass forWidth(double width) {
    for (final WindowClass c in <WindowClass>[large, expanded, medium]) {
      if (width >= c.layout.minWidth) {
        return c;
      }
    }
    return compact;
  }

  /// The class of the window around [context] (`MediaQuery` size).
  static WindowClass of(BuildContext context) =>
      forWidth(MediaQuery.sizeOf(context).width);
}
