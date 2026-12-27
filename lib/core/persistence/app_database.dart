// T-070: the app database (ADR-0003: drift over SQLite, one writer
// connection; DATA_MODEL §9 MG-01, MG-03).
//
// drift without code generation: custom statements only, so the app needs
// no build_runner/drift_dev (CB-9). Promoted from the T-002/T-006 spike
// (its `spike_database.dart`):
// - every pending step and `PRAGMA user_version` run in ONE transaction
//   (MG-01). drift does not wrap migrations in a transaction by itself, so
//   this class does;
// - a file written by a newer build is refused before any write (MG-03);
// - on every open, `schema_migrations` must match this build's steps and
//   checksums, so an edited released step is caught.
// T-100: module steps (MG-05; ADVISOR_REPLY-021): pending module steps run
// after the core steps in the same transaction, or alone in one transaction
// on open; each is recorded in `module_schema` and verified on every open; a
// module recorded higher than the build is refused before any write; rows of
// a module absent from this build are left untouched and unchecked (I-10).
// T-102: when module steps alone are pending, [AppDatabase.beforeModuleOnlySteps]
// runs first (the native bootstrap takes the MG-02 recovery copy there);
// nothing is written before it and a throw stops the open.
// Open it through `open_app_database.dart`; UI never sees this class
// (AGENTS.md: only use-case interfaces).

import 'package:drift/drift.dart';

import 'app_schema.dart';
import 'migration.dart';

/// MG-03: the file was written by a newer build.
final class SchemaTooNewException implements Exception {
  const SchemaTooNewException(this.fileVersion, this.supportedVersion);

  /// `user_version` found in the file.
  final int fileVersion;

  /// Highest version this build knows.
  final int supportedVersion;

  @override
  String toString() => 'SchemaTooNewException: file is v$fileVersion, '
      'this build supports up to v$supportedVersion (MG-03)';
}

/// `schema_migrations` does not match the steps of this build.
final class MigrationHistoryException implements Exception {
  const MigrationHistoryException(this.message);

  /// What did not match.
  final String message;

  @override
  String toString() => 'MigrationHistoryException: $message';
}

/// MG-05 + MG-03: the file records more steps of a module than this build
/// knows.
final class ModuleSchemaTooNewException implements Exception {
  const ModuleSchemaTooNewException(
      this.moduleId, this.fileVersion, this.supportedVersion);

  /// The module.
  final String moduleId;

  /// `MAX(version)` recorded for [moduleId] in the file.
  final int fileVersion;

  /// Highest step of [moduleId] this build knows.
  final int supportedVersion;

  @override
  String toString() => 'ModuleSchemaTooNewException: module $moduleId is '
      'v$fileVersion in the file, this build supports up to '
      'v$supportedVersion (MG-05, MG-03)';
}

/// UTC instant with milliseconds, e.g. `2026-12-11T06:00:00.000Z`.
String _utcNow() => DateTime.now().toUtc().toIso8601String();

/// The app database. Tests may pass a different [migrations] list.
final class AppDatabase extends GeneratedDatabase {
  AppDatabase(
    super.executor, {
    List<Migration> migrations = appMigrations,
    List<ModuleMigrations> modules = const <ModuleMigrations>[],
    String Function() now = _utcNow,
    Future<void> Function()? beforeModuleOnlySteps,
  })  : _migrations = migrations,
        _modules = modules,
        _now = now,
        _beforeModuleOnlySteps = beforeModuleOnlySteps {
    _checkOrder(migrations, 'migration');
    final Set<String> ids = <String>{};
    for (final ModuleMigrations module in modules) {
      if (module.moduleId.isEmpty || !ids.add(module.moduleId)) {
        throw ArgumentError('module ids must be non-empty and unique');
      }
      _checkOrder(module.steps, 'module ${module.moduleId} step');
    }
    if (modules.isNotEmpty && migrations.length < moduleSchemaCoreVersion) {
      throw ArgumentError(
          'module steps need core step v$moduleSchemaCoreVersion');
    }
  }

  static void _checkOrder(List<Migration> steps, String what) {
    for (int i = 0; i < steps.length; i++) {
      if (steps[i].version != i + 1) {
        throw ArgumentError('$what versions must be 1..n in order');
      }
    }
  }

  final List<Migration> _migrations;
  final List<ModuleMigrations> _modules;
  final String Function() _now;

  /// Called once, before any write, when the core is current and only
  /// module steps are pending (MG-02 with MG-05). A throw stops the open.
  final Future<void> Function()? _beforeModuleOnlySteps;

  @override
  int get schemaVersion => _migrations.length;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      const <TableInfo<Table, Object?>>[];

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) => _migrate(0, schemaVersion),
        onUpgrade: (Migrator m, int from, int to) => _migrate(from, to),
        beforeOpen: (OpeningDetails details) async {
          // Has no effect inside a transaction, so it is set here.
          await customStatement('PRAGMA foreign_keys = ON');
          await _checkHistory();
          // Only module steps pending (core unchanged): one transaction.
          // No transaction is open and nothing has been written yet, so
          // the file on disk is complete for the MG-02 copy (T-102).
          if (_modules.isNotEmpty &&
              (await _pendingModuleSteps()).isNotEmpty) {
            await _beforeModuleOnlySteps?.call();
            await transaction(_applyModuleSteps);
          }
        },
      );

  Future<void> _migrate(int from, int to) async {
    if (from > to) {
      throw SchemaTooNewException(from, to); // MG-03, before any write
    }
    if (_modules.isNotEmpty && from >= moduleSchemaCoreVersion) {
      await _pendingModuleSteps(); // MG-05 refusals, before any write
    }
    await transaction(() async {
      for (final Migration step in _migrations) {
        if (step.version <= from || step.version > to) {
          continue;
        }
        for (final String sql in step.statements) {
          await customStatement(sql);
        }
        await customStatement(
          'INSERT INTO schema_migrations (version, applied_at, checksum) '
          'VALUES (?, ?, ?)',
          <Object?>[step.version, _now(), step.checksum],
        );
      }
      await customStatement('PRAGMA user_version = $to');
      if (_modules.isNotEmpty) {
        await _applyModuleSteps(); // after the core steps, same transaction
      }
    });
  }

  /// The steps of each build module not yet in `module_schema`, in module
  /// list order. Throws [ModuleSchemaTooNewException] or
  /// [MigrationHistoryException] when the recorded rows of a build module
  /// are not a prefix of its steps (MG-05 with MG-01, MG-03). Rows of a
  /// module absent from this build are not read (I-10). Reads only.
  Future<List<(String, Migration)>> _pendingModuleSteps() async {
    final List<(String, Migration)> pending = <(String, Migration)>[];
    for (final ModuleMigrations module in _modules) {
      final List<QueryRow> rows = await customSelect(
        'SELECT version, checksum FROM module_schema WHERE module_id = ? '
        'ORDER BY version',
        variables: <Variable<Object>>[Variable<String>(module.moduleId)],
      ).get();
      if (rows.isNotEmpty) {
        final int recorded = rows.last.read<int>('version');
        if (recorded > module.steps.length) {
          throw ModuleSchemaTooNewException(
              module.moduleId, recorded, module.steps.length);
        }
      }
      for (int i = 0; i < rows.length; i++) {
        final int version = rows[i].read<int>('version');
        final Migration step = module.steps[i];
        if (version != step.version ||
            rows[i].read<String>('checksum') != step.checksum) {
          throw MigrationHistoryException(
              'module ${module.moduleId} step $version differs from the build');
        }
      }
      for (final Migration step in module.steps.skip(rows.length)) {
        pending.add((module.moduleId, step));
      }
    }
    return pending;
  }

  /// Runs and records every pending module step. Call inside a transaction.
  Future<void> _applyModuleSteps() async {
    for (final (String moduleId, Migration step)
        in await _pendingModuleSteps()) {
      for (final String sql in step.statements) {
        await customStatement(sql);
      }
      await customStatement(
        'INSERT INTO module_schema (module_id, version, applied_at, checksum) '
        'VALUES (?, ?, ?, ?)',
        <Object?>[moduleId, step.version, _now(), step.checksum],
      );
    }
  }

  /// Current version of [moduleId] = `MAX(version)` in `module_schema`, or
  /// 0 when none of its steps is recorded (MG-05).
  Future<int> moduleVersion(String moduleId) async {
    final QueryRow row = await customSelect(
      'SELECT COALESCE(MAX(version), 0) AS v FROM module_schema '
      'WHERE module_id = ?',
      variables: <Variable<Object>>[Variable<String>(moduleId)],
    ).getSingle();
    return row.read<int>('v');
  }

  Future<void> _checkHistory() async {
    final List<QueryRow> rows = await customSelect(
      'SELECT version, checksum FROM schema_migrations ORDER BY version',
    ).get();
    if (rows.length != _migrations.length) {
      throw MigrationHistoryException(
        '${rows.length} recorded steps, build has ${_migrations.length}',
      );
    }
    for (int i = 0; i < rows.length; i++) {
      final int version = rows[i].read<int>('version');
      final String checksum = rows[i].read<String>('checksum');
      final Migration step = _migrations[i];
      if (version != step.version || checksum != step.checksum) {
        throw MigrationHistoryException('step $version differs from the build');
      }
    }
  }

  /// `PRAGMA user_version` of the open database (MG-01).
  Future<int> userVersion() async {
    final QueryRow row = await customSelect('PRAGMA user_version').getSingle();
    return row.read<int>('user_version');
  }
}
