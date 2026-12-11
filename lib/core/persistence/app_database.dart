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

/// UTC instant with milliseconds, e.g. `2026-12-11T06:00:00.000Z`.
String _utcNow() => DateTime.now().toUtc().toIso8601String();

/// The app database. Tests may pass a different [migrations] list.
final class AppDatabase extends GeneratedDatabase {
  AppDatabase(
    super.executor, {
    List<Migration> migrations = appMigrations,
    String Function() now = _utcNow,
  })  : _migrations = migrations,
        _now = now {
    for (int i = 0; i < migrations.length; i++) {
      if (migrations[i].version != i + 1) {
        throw ArgumentError('migration versions must be 1..n in order');
      }
    }
  }

  final List<Migration> _migrations;
  final String Function() _now;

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
        },
      );

  Future<void> _migrate(int from, int to) async {
    if (from > to) {
      throw SchemaTooNewException(from, to); // MG-03, before any write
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
    });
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
