// T-075: composition root (ADR-0003, ADR-0009 §1, ADR-UI-011).
// Opens app storage (the database file on native targets, memory on web),
// starts the theme engine on it and runs the app shell.
import 'package:bluehesab_mini/app/bootstrap/app_shell.dart';
import 'package:bluehesab_mini/app/bootstrap/app_storage.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/core/accounts/account_use_cases.dart';
import 'package:flutter/widgets.dart';

export 'package:bluehesab_mini/app/bootstrap/app_shell.dart'
    show BlueHesabApp, HomeRoute, startThemeEngine;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppStorage storage = await openAppStorage();
  final AppThemeController themes = await startThemeEngine(storage.settings);
  // T-083: Home reads the accounts through the use-case (CM-01).
  runApp(BlueHesabApp(
    themes: themes,
    accounts: ListActiveAccounts(storage.accounts),
  ));
}
