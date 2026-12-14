// T-075: native app storage (ADR-0003; MG-01, MG-03). The directory is
// injected (a temp folder) because `path_provider` has no platform channel
// in `flutter test`. Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/app/bootstrap/app_storage_base.dart';
import 'package:bluehesab_mini/app/bootstrap/app_storage_native.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t075_storage_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File dbFile(Directory d) =>
      File('${d.path}${Platform.pathSeparator}$appDatabaseFileName');

  test('creates the database in the given directory (made if missing) and '
      'keeps a theme across close and reopen', () async {
    final Directory nested =
        Directory('${dir.path}${Platform.pathSeparator}support');
    expect(nested.existsSync(), isFalse);

    final AppStorage first = await openNativeAppStorage(() async => nested);
    expect(first.persistent, isTrue);
    expect(first.openError, isNull);
    expect(dbFile(nested).existsSync(), isTrue);
    await Settings(first.settings).write(SettingsKeys.theme, ThemeChoice.glow);
    await first.close();

    final AppStorage second = await openNativeAppStorage(() async => nested);
    expect(second.persistent, isTrue);
    expect(await Settings(second.settings).read(SettingsKeys.theme),
        ThemeChoice.glow);
    await second.close();
  });

  test('MG-03: a file newer than the build falls back to memory, keeps the '
      'error and leaves the file unchanged', () async {
    final AppDatabase db = openAppDatabase(dbFile(dir));
    await db.customStatement(
        'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)',
        <Object?>['ui.theme', '"plum"', '2026-12-13T06:00:00.000Z']);
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();
    final List<int> bytes = dbFile(dir).readAsBytesSync();

    final AppStorage storage = await openNativeAppStorage(() async => dir);
    expect(storage.persistent, isFalse);
    expect(storage.openError, isA<SchemaTooNewException>());
    // The fallback store is empty: the default theme, not the file's row.
    expect(await Settings(storage.settings).read(SettingsKeys.theme),
        ThemeChoice.ivory);
    await storage.close();
    expect(dbFile(dir).readAsBytesSync(), bytes);
  });

  test('a failing directory provider falls back to memory', () async {
    final AppStorage storage = await openNativeAppStorage(
        () async => throw const FileSystemException('no support directory'));
    expect(storage.persistent, isFalse);
    expect(storage.openError, isA<FileSystemException>());
    await Settings(storage.settings).write(SettingsKeys.theme, ThemeChoice.clay);
    expect(await Settings(storage.settings).read(SettingsKeys.theme),
        ThemeChoice.clay);
  });

  test('negative control: a healthy file is used, not the fallback', () async {
    final AppDatabase db = openAppDatabase(dbFile(dir));
    await db.userVersion();
    await db.close();
    final AppStorage storage = await openNativeAppStorage(() async => dir);
    expect(storage.persistent, isTrue);
    expect(storage.openError, isNull);
    await storage.close();
  });
}
