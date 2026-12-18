// T-075: app storage on native targets (ADR-0003: one SQLite file, one
// writer connection per process). The only file of the app that imports
// `path_provider` (OPEN_SOURCE_AUDIT §A: application-support directory only,
// never on web).

import 'dart:io';

import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/settings/sqlite_settings_store.dart';
import 'package:path_provider/path_provider.dart';

import 'app_storage_base.dart';

/// Name of the app database file inside the application-support directory.
const String appDatabaseFileName = 'bluehesab_mini.sqlite';

/// Opens app storage in the platform's application-support directory.
Future<AppStorage> openAppStorage() =>
    openNativeAppStorage(getApplicationSupportDirectory);

/// Opens (creates or migrates, MG-01) the database in the directory that
/// [directory] gives. Any failure — the directory, a file newer than this
/// build (MG-03), a history that does not match — falls back to an
/// in-memory store with [AppStorage.openError] set; the file is never
/// modified or deleted here.
Future<AppStorage> openNativeAppStorage(
    Future<Directory> Function() directory) async {
  AppDatabase? db;
  try {
    final Directory dir = await directory();
    await dir.create(recursive: true);
    final AppDatabase opened = openAppDatabase(
        File('${dir.path}${Platform.pathSeparator}$appDatabaseFileName'));
    db = opened;
    // drift opens lazily: force the open (and its migration or refusal)
    // here, not later inside the first theme refresh.
    await opened.userVersion();
    return AppStorage.persistent(SqliteSettingsStore(opened), opened.close,
        accounts: SqliteAccountRepository(opened));
  } on Object catch (error) {
    try {
      await db?.close();
    } on Object catch (_) {
      // The connection never opened; nothing to release.
    }
    return AppStorage.memory(openError: error);
  }
}
