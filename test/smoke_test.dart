// T-001 smoke test (SP-01), updated in T-075 and T-077: the app starts on
// the theme engine and opens on the right-to-left Home page (HM-01) with
// the HMX-02 title. T-083: with no account the balance card shows the
// HMX-04 message, without a button until account creation exists.
// T-089: the card now comes from GetHomeBalance (still empty with no account).
import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:bluehesab_mini/design/components/app_button.dart';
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
    await tester.pumpWidget(BlueHesabApp(
      themes: themes,
      balance: GetHomeBalance(
          InMemoryAccountRepository(), InMemoryTransactionRepository()),
      formatter: MoneyFormatter(
          unit: RialDisplayUnit.toman,
          digits: DigitSet.persian,
          words: formatterWordsFa()),
    ));
    await tester.pump();

    final page = find.byKey(HomePage.pageKey);
    expect(page, findsOneWidget);
    expect(Directionality.of(tester.element(page)), TextDirection.rtl);
    expect(find.byType(PageHeader), findsOneWidget);
    expect(find.text(CopyFa.hmx02Title), findsOneWidget);
    // HM-03, HMX-04: no account yet → the empty balance card, no button.
    final Finder card = find.byKey(HomePage.balanceKey);
    expect(card, findsOneWidget);
    expect(
        find.descendant(of: card, matching: find.text(CopyFa.hmx04Empty)),
        findsOneWidget);
    expect(find.byType(AppButton), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    themes.dispose();
  });
}
