// T-075: app storage on native targets (ADR-0003: one SQLite file, one
// writer connection per process). The only file of the app that imports
// `path_provider` (OPEN_SOURCE_AUDIT §A: application-support directory only,
// never on web).
// T-084: before the database is opened, an older file gets its MG-02
// recovery copy (`recovery_copy.dart`); a copy that cannot be written stops
// the open, so no migration runs and the file is untouched.
// T-089: the transactions repository shares the same connection.
// T-102: the file is opened with the app's module list (MG-05); when only
// module steps are pending, the MG-02 copy is taken before they run; the
// `budget` limits repository shares the same connection.

import 'dart:io';

import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/persistence/recovery_copy.dart';
import 'package:bluehesab_mini/core/settings/sqlite_settings_store.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/features/budget/budget_schema.dart';
import 'package:bluehesab_mini/features/budget/sqlite_budget_limit_repository.dart';
import 'package:path_provider/path_provider.dart';

import '../module_list.dart';
import 'app_storage_base.dart';

/// Name of the app database file inside the application-support directory.
const String appDatabaseFileName = 'bluehesab_mini.sqlite';

/// Opens app storage in the platform's application-support directory.
Future<AppStorage> openAppStorage() =>
    openNativeAppStorage(getApplicationSupportDirectory);

/// Opens (creates or migrates, MG-01) the database in the directory that
/// [directory] gives. A file older than this build is first copied for
/// recovery (MG-02, stamped with [now]); so is a current file when only
/// steps of [modules] (default: the app's module list) are pending
/// (MG-05). Any failure — the directory, the recovery copy, a file newer
/// than this build (MG-03), a history that does not match — falls back to
/// an in-memory store with [AppStorage.openError] set; the file is never
/// modified or deleted here.
Future<AppStorage> openNativeAppStorage(
  Future<Directory> Function() directory, {
  DateTime Function() now = DateTime.now,
  List<ModuleMigrations>? modules,
}) async {
  // T-103: the default comes from the descriptor list (not a const).
  final List<ModuleMigrations> steps = modules ?? appModuleMigrations;
  AppDatabase? db;
  try {
    final Directory dir = await directory();
    await dir.create(recursive: true);
    final File file =
        File('${dir.path}${Platform.pathSeparator}$appDatabaseFileName');
    final String stamp = recoveryStamp(now());
    copyForRecovery(file, targetVersion: appMigrations.length, stamp: stamp);
    final AppDatabase opened = openAppDatabase(file,
        modules: steps,
        beforeModuleOnlySteps: () async {
          copyForModuleRecovery(file, stamp: stamp);
        });
    db = opened;
    // drift opens lazily: force the open (and its migration or refusal)
    // here, not later inside the first theme refresh.
    await opened.userVersion();
    return AppStorage.persistent(SqliteSettingsStore(opened), opened.close,
        accounts: SqliteAccountRepository(opened),
        transactions: SqliteTransactionRepository(opened),
        budgetLimits: steps.any(
                (ModuleMigrations m) => m.moduleId == budgetModuleId)
            ? SqliteBudgetLimitRepository(opened)
            : null);
  } on Object catch (error) {
    try {
      await db?.close();
    } on Object catch (_) {
      // The connection never opened; nothing to release.
    }
    return AppStorage.memory(openError: error);
  }
}
