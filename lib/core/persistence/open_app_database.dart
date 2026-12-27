// T-070: opening the app database on native targets (ADR-0003). One
// returned instance is the single writer connection; keep one per process.
// Native only (dart:io, dart:ffi through drift): the web demo never imports
// this file (ADR-0009: no finance data on web).
// T-100: [ModuleMigrations] come from the app's module list (MG-05).
// T-102: [beforeModuleOnlySteps] is where the bootstrap takes the MG-02 copy
// when only module steps are pending.

import 'dart:io';

import 'package:drift/native.dart';

import 'app_database.dart';
import 'app_schema.dart';
import 'migration.dart';

/// Opens (creates or migrates on first use) the database stored in [file].
AppDatabase openAppDatabase(
  File file, {
  List<Migration> migrations = appMigrations,
  List<ModuleMigrations> modules = const <ModuleMigrations>[],
  Future<void> Function()? beforeModuleOnlySteps,
}) =>
    AppDatabase(NativeDatabase(file),
        migrations: migrations,
        modules: modules,
        beforeModuleOnlySteps: beforeModuleOnlySteps);

/// A database that lives in memory only (tests).
AppDatabase openInMemoryAppDatabase({
  List<Migration> migrations = appMigrations,
  List<ModuleMigrations> modules = const <ModuleMigrations>[],
}) =>
    AppDatabase(NativeDatabase.memory(),
        migrations: migrations, modules: modules);
