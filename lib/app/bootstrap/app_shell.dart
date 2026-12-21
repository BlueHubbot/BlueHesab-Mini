// T-075: the app shell — the theme engine on the app's settings store
// (ADR-UI-011 §1–§2, TK-03) around the right-to-left root.
//
// - No raw colors, sizes or durations (TK-13): colours come from the applied
//   theme's `ThemeData` (`appThemeData`).
// - No user-facing strings (CM-10): texts come from the catalog.
// - T-077: the app opens on the Home page (HM-01) with its real data: the
//   title HMX-02 only. No date subtitle until the calendar layer exists
//   (ADR-UI-004) and no balance card until the accounts use case exists
//   (T-077 non-goals); fixture data never reaches the app (SG-02, SE-15).
// - T-083: Home asks `ListActiveAccounts` once; no active account → the
//   balance card's empty state (HM-03, HMX-04). The «ساخت حساب» action is
//   passed only when a create-account callback exists (the SD-05 sheet is
//   a later packet), so the app never shows a dead button. With accounts the
//   card stays absent until the balance use-case (DD-06).
// - T-089: Home asks `GetHomeBalance` once instead: no active account → the
//   HMX-04 empty state (unchanged); otherwise the ready card with the real
//   total(s), formatted by the central formatter built from the stored
//   display settings (MN-01, MN-02, NM-01; SC-05). Month rows wait for the
//   calendar layer (I-08, ADR-UI-004).
// - Font: platform default (`system`) until ADR-UI-003 is accepted.

import 'dart:async';

import 'package:bluehesab_mini/app/label_joins_fa.dart';
import 'package:bluehesab_mini/app/theme/app_theme_builder.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/app/theme/theme_switch_observer.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/settings/theme_settings.dart';
import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/design/theme/custom_theme_contrast.dart';
import 'package:bluehesab_mini/features/home/home_balance_card.dart';
import 'package:bluehesab_mini/features/home/home_page.dart';
import 'package:bluehesab_mini/features/home/home_vm.dart';
import 'package:flutter/material.dart';

/// Builds the theme engine on [store] and reads the theme in effect now, so
/// the first frame already paints the stored theme. [clock] gives the local
/// time (tests); default: now.
Future<AppThemeController> startThemeEngine(SettingsStore store,
    {DateTime Function()? clock}) async {
  final AppThemeController controller = AppThemeController(
    ThemeSettings(Settings(store, clock: clock), const GuardTextContrastCheck()),
    clock: clock,
  );
  await controller.refresh();
  return controller;
}

/// Root widget: the applied theme, sheets and dialogs holding it
/// (`ThemeSwitchObserver`), everything right-to-left.
class BlueHesabApp extends StatelessWidget {
  const BlueHesabApp(
      {super.key, required this.themes, this.balance, this.formatter});

  /// The theme engine; owned by `main`.
  final AppThemeController themes;

  /// The balance use-case (CM-01); null: Home shows no balance card.
  final GetHomeBalance? balance;

  /// The central money formatter (MN-01); needed with [balance].
  final MoneyFormatter? formatter;

  @override
  Widget build(BuildContext context) => AppThemeBuilder(
        controller: themes,
        builder: (BuildContext context, ThemeData theme) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          navigatorObservers: <NavigatorObserver>[ThemeSwitchObserver(themes)],
          // Persian-first: everything below the app root is right-to-left.
          // Localization delegates arrive with the copy catalog (CM-10).
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: HomeRoute(balance: balance, formatter: formatter),
        ),
      );
}

/// The first page: Home with what the app knows today (T-077, T-083,
/// T-089).
class HomeRoute extends StatefulWidget {
  const HomeRoute(
      {super.key, this.balance, this.formatter, this.onCreateAccount})
      : assert(balance == null || formatter != null,
            'MN-01: amounts need the central formatter');

  /// Asked once for the card's numbers; null: no balance card.
  final GetHomeBalance? balance;

  /// Formats every amount on the card (MN-01, CA-01).
  final MoneyFormatter? formatter;

  /// Opens account creation (SD-05); null until that sheet exists, and then
  /// the HMX-04 button is not shown.
  final VoidCallback? onCreateAccount;

  @override
  State<HomeRoute> createState() => _HomeRouteState();
}

class _HomeRouteState extends State<HomeRoute> {
  /// Null while unknown (no use-case, or the answer is pending or failed).
  HomeBalance? _balance;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final GetHomeBalance? balance = widget.balance;
    if (balance == null) {
      return;
    }
    final HomeBalance value;
    try {
      // No month range until the calendar layer exists (I-08, ADR-UI-004).
      value = await balance();
    } on Object catch (_) {
      // The card's error state (ErrorState, HM-07) waits for ADR-UI-005;
      // until then an unreadable store or an over-long total (AM-01) leaves
      // the card absent.
      return;
    }
    if (mounted) {
      setState(() => _balance = value);
    }
  }

  StateVM? _balanceEmpty() {
    final HomeBalance? b = _balance;
    if (b == null || b.hasAccount) {
      return null;
    }
    final VoidCallback? create = widget.onCreateAccount;
    return StateVM.empty(
      title: CopyFa.hmx04Empty,
      action: create == null
          ? null
          : StateAction(label: CopyFa.hmx04CreateAccount, onPressed: create),
    );
  }

  BalanceCardVM? _ready() {
    final HomeBalance? b = _balance;
    final MoneyFormatter? f = widget.formatter;
    if (b == null || f == null) {
      return null;
    }
    return balanceCardVM(b, f);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: HomePage(
          vm: HomeVM(
            title: CopyFa.hmx02Title,
            balance: _ready(),
            balanceEmpty: _balanceEmpty(),
          ),
          joins: labelJoinsFa(),
        ),
      );
}
