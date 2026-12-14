// T-076: window classes of table 2-5 from the window width.

import 'package:bluehesab_mini/design/layout/window_class.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('table 2-5 boundaries', () {
    const Map<double, WindowClass> cases = <double, WindowClass>{
      0: WindowClass.compact,
      360: WindowClass.compact,
      599: WindowClass.compact,
      599.5: WindowClass.compact,
      600: WindowClass.medium,
      839: WindowClass.medium,
      840: WindowClass.expanded,
      1199: WindowClass.expanded,
      1200: WindowClass.large,
      2560: WindowClass.large,
    };
    cases.forEach((double width, WindowClass expected) {
      expect(WindowClass.forWidth(width), expected, reason: 'width $width');
    });
  });

  test('each class carries its own layout tokens', () {
    expect(WindowClass.compact.layout, same(DesignTokens.layoutCompact));
    expect(WindowClass.medium.layout, same(DesignTokens.layoutMedium));
    expect(WindowClass.expanded.layout, same(DesignTokens.layoutExpanded));
    expect(WindowClass.large.layout, same(DesignTokens.layoutLarge));
  });

  test('only Expanded and Large have TopBar (PG-02)', () {
    expect(
        WindowClass.values.where((WindowClass c) => c.hasTopBar).toList(),
        <WindowClass>[WindowClass.expanded, WindowClass.large]);
  });
}
