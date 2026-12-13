// T-075: composition root (ADR-0003, ADR-0009 §1, ADR-UI-011).
// Opens app storage (the database file on native targets, memory on web),
// starts the theme engine on it and runs the app shell.
import 'package:bluehesab_mini/app/bootstrap/app_shell.dart';
import 'package:bluehesab_mini/app/bootstrap/app_storage.dart';
import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:flutter/widgets.dart';

export 'package:bluehesab_mini/app/bootstrap/app_shell.dart'
    show BlueHesabApp, EmptyRtlPage, startThemeEngine;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppStorage storage = await openAppStorage();
  final AppThemeController themes = await startThemeEngine(storage.settings);
  runApp(BlueHesabApp(themes: themes));
}
