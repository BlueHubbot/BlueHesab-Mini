// T-075: the app shell paints the stored theme from the first frame
// (ADR-UI-011 §1–§2, TK-03), stays right-to-left, and the release entry
// point keeps native code behind the conditional import (ADR-0009 §1).
// T-077: the root page is now the Home page.
// T-083: Home asks ListActiveAccounts (HM-03, HMX-04; CM-01).

import 'dart:io';

import 'package:bluehesab_mini/app/bootstrap/app_shell.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/account_use_cases.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/theme/app_theme_data.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/features/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime noon() => DateTime(2026, 12, 13, 12);

Future<void> pumpShell(WidgetTester tester, AppThemeController c) async {
  await tester.pumpWidget(BlueHesabApp(themes: c));
}

BuildContext pageContext(WidgetTester tester) =>
    tester.element(find.byKey(HomePage.pageKey));

Future<void> done(WidgetTester tester, AppThemeController c) async {
  await tester.pumpWidget(const SizedBox.shrink());
  c.dispose();
}

void main() {
  testWidgets('an empty store paints Ivory, right-to-left', (tester) async {
    final AppThemeController c =
        await startThemeEngine(InMemorySettingsStore(), clock: noon);
    await pumpShell(tester, c);
    final BuildContext ctx = pageContext(tester);
    expect(identical(ctx.colors, DesignTokens.colorsIvory), isTrue);
    expect(Theme.of(ctx).brightness, Brightness.light);
    expect(Directionality.of(ctx), TextDirection.rtl);
    expect(tester.takeException(), isNull);
    await done(tester, c);
  });

  testWidgets('a stored Glow paints on the first frame, before any timer',
      (tester) async {
    final InMemorySettingsStore store = InMemorySettingsStore();
    await Settings(store).write(SettingsKeys.theme, ThemeChoice.glow);
    final AppThemeController c = await startThemeEngine(store, clock: noon);
    await pumpShell(tester, c);
    final BuildContext ctx = pageContext(tester);
    expect(identical(ctx.colors, DesignTokens.colorsGlow), isTrue);
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Directionality.of(ctx), TextDirection.rtl);
    await done(tester, c);
  });

  group('T-083: balance card from ListActiveAccounts (HM-03, HMX-04)', () {
    Future<void> pumpHome(WidgetTester tester, AppThemeController c,
        AccountRepository repo) async {
      await tester.pumpWidget(
          BlueHesabApp(themes: c, accounts: ListActiveAccounts(repo)));
      await tester.pump();
    }

    testWidgets('no account: the HMX-04 message in the card, no button',
        (tester) async {
      final AppThemeController c =
          await startThemeEngine(InMemorySettingsStore(), clock: noon);
      await pumpHome(tester, c, InMemoryAccountRepository());
      expect(
          find.descendant(
              of: find.byKey(HomePage.balanceKey),
              matching: find.text(CopyFa.hmx04Empty)),
          findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
      await done(tester, c);
    });

    testWidgets('one active account: no empty state (balance is DD-06, later)',
        (tester) async {
      final AppThemeController c =
          await startThemeEngine(InMemorySettingsStore(), clock: noon);
      final InMemoryAccountRepository repo = InMemoryAccountRepository();
      await CreateAccount(repo)(
          name: 'Wallet',
          kind: AccountKind.cash,
          opening: Money(BigInt.zero, Currency.irr));
      await pumpHome(tester, c, repo);
      expect(find.byKey(HomePage.balanceKey), findsNothing);
      expect(find.text(CopyFa.hmx04Empty), findsNothing);
      await done(tester, c);
    });

    testWidgets('an unreadable list leaves the card absent, no exception',
        (tester) async {
      final AppThemeController c =
          await startThemeEngine(InMemorySettingsStore(), clock: noon);
      await pumpHome(tester, c, _FailingAccounts());
      expect(find.byKey(HomePage.balanceKey), findsNothing);
      expect(tester.takeException(), isNull);
      await done(tester, c);
    });

    testWidgets('without the use-case there is no balance card',
        (tester) async {
      final AppThemeController c =
          await startThemeEngine(InMemorySettingsStore(), clock: noon);
      await pumpShell(tester, c);
      await tester.pump();
      expect(find.byKey(HomePage.balanceKey), findsNothing);
      await done(tester, c);
    });

    testWidgets('a create-account callback shows «ساخت حساب» and is called',
        (tester) async {
      int taps = 0;
      await tester.pumpWidget(MaterialApp(
        theme: appThemeData(DesignTokens.colorsIvory),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: HomeRoute(
            accounts: ListActiveAccounts(InMemoryAccountRepository()),
            onCreateAccount: () => taps++,
          ),
        ),
      ));
      await tester.pump();
      expect(find.text(CopyFa.hmx04CreateAccount), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      expect(taps, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  test('native code stays behind the conditional import (ADR-0009 §1)', () {
    final List<File> files = <File>[
      File('lib/main.dart'),
      ...Directory('lib/app')
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.dart')),
    ];
    final List<String> hits = <String>[
      for (final File f in files)
        if (!f.path.endsWith('app_storage_native.dart'))
          ...nativeHits(f.path.replaceAll(r'\', '/'), f.readAsStringSync()),
    ];
    expect(hits, isEmpty);
  });

  test('negative control: the scan finds native imports', () {
    expect(
        nativeHits('lib/app/x.dart',
            "import 'dart:io';\nimport 'package:path_provider/path_provider.dart';\n"),
        hasLength(2));
    expect(
        nativeHits('lib/app/y.dart',
            "export 'a.dart'\n    if (dart.library.ffi) 'app_storage_native.dart';\n"),
        isEmpty);
  });
}

/// Imports or exports of native-only code in [source]; the conditional
/// export's `if (dart.library.ffi)` line is the one allowed reference.
List<String> nativeHits(String path, String source) {
  const List<String> nativeOnly = <String>[
    'dart:io',
    'dart:ffi',
    'package:drift/native.dart',
    'package:path_provider/',
    'open_app_database.dart',
    'recovery_copy.dart',
    'app_storage_native.dart',
  ];
  return <String>[
    for (final String line in source.split('\n'))
      if (line.trim().startsWith('import ') || line.trim().startsWith('export '))
        for (final String n in nativeOnly)
          if (line.contains(n)) '$path: ${line.trim()}',
  ];
}

/// A store whose list always fails (database error stand-in).
final class _FailingAccounts implements AccountRepository {
  @override
  Future<void> insert(Account account) async =>
      throw StateError('synthetic failure');

  @override
  Future<List<Account>> listActive() async =>
      throw StateError('synthetic failure');
}
