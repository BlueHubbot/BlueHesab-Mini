// T-075: composition root (ADR-0003, ADR-0009 §1, ADR-UI-011).
// Opens app storage (the database file on native targets, memory on web),
// starts the theme engine on it and runs the app shell.
// T-089: Home reads its balance through `GetHomeBalance` and formats it with
// the central formatter built from the stored display settings (MN-01).
import 'package:bluehesab_mini/app/app_money_formatter.dart';
import 'package:bluehesab_mini/app/bootstrap/app_shell.dart';
import 'package:bluehesab_mini/app/bootstrap/app_storage.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:flutter/widgets.dart';

export 'package:bluehesab_mini/app/bootstrap/app_shell.dart'
    show BlueHesabApp, HomeRoute, startThemeEngine;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppStorage storage = await openAppStorage();
  final AppThemeController themes = await startThemeEngine(storage.settings);
  final MoneyFormatter formatter =
      await appMoneyFormatter(Settings(storage.settings));
  // T-083, T-089: Home reads the balance through the use-case (CM-01).
  runApp(BlueHesabApp(
    themes: themes,
    balance: GetHomeBalance(storage.accounts, storage.transactions),
    formatter: formatter,
  ));
}
