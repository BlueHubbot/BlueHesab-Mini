// T-001 smoke test (SP-01), updated in T-075: the app starts on the theme
// engine and the root page is RTL.
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts with an empty right-to-left page', (tester) async {
    final AppThemeController themes =
        await startThemeEngine(InMemorySettingsStore());
    await tester.pumpWidget(BlueHesabApp(themes: themes));

    final page = find.byKey(const Key('empty-rtl-page'));
    expect(page, findsOneWidget);
    expect(Directionality.of(tester.element(page)), TextDirection.rtl);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    themes.dispose();
  });
}
