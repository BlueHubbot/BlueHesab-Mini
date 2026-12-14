// T-001 smoke test (SP-01), updated in T-075 and T-077: the app starts on
// the theme engine and opens on the right-to-left Home page (HM-01) with
// the HMX-02 title.
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/design/components/page_header.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/features/home/home_page.dart';
import 'package:bluehesab_mini/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app opens on the right-to-left Home page', (tester) async {
    final AppThemeController themes =
        await startThemeEngine(InMemorySettingsStore());
    await tester.pumpWidget(BlueHesabApp(themes: themes));

    final page = find.byKey(HomePage.pageKey);
    expect(page, findsOneWidget);
    expect(Directionality.of(tester.element(page)), TextDirection.rtl);
    expect(find.byType(PageHeader), findsOneWidget);
    expect(find.text(CopyFa.hmx02Title), findsOneWidget);
    // No balance card and no date until their packets (T-077 non-goals).
    expect(find.byKey(HomePage.balanceKey), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    themes.dispose();
  });
}
