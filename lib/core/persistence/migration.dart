// T-070: one forward-only schema step (DATA_MODEL §9 MG-01).
//
// Promoted from the T-002/T-006 money spike (its `schema.dart`).
// The checksum is stored in `schema_migrations.checksum`, so an edited
// released step is caught on the next open.

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Lower-case hex SHA-256 (FIPS 180-4) of the UTF-8 bytes of [text].
String sha256Hex(String text) => sha256.convert(utf8.encode(text)).toString();

/// One forward-only schema step (MG-01).
final class Migration {
  const Migration(this.version, this.statements);

  /// The `PRAGMA user_version` after this step.
  final int version;

  /// SQL statements, run in order inside the migration transaction.
  final List<String> statements;

  /// Recorded in `schema_migrations.checksum`; detects an edited step.
  String get checksum => sha256Hex(statements.join('\n;\n'));

  @override
  String toString() => 'Migration($version)';
}

/// T-100: the schema steps one module declares (DATA_MODEL §9 MG-05;
/// ADVISOR_REPLY-021). The app passes these from its module list; the core
/// never imports a module (MDC-T7). Each applied step is one
/// `module_schema` row (`module_id`, `version`, `applied_at`, `checksum`).
final class ModuleMigrations {
  const ModuleMigrations(this.moduleId, this.steps);

  /// Module id as in the module list, e.g. `budget`.
  final String moduleId;

  /// Forward-only steps, version 1 first; never edit a released one.
  final List<Migration> steps;

  @override
  String toString() => 'ModuleMigrations($moduleId, ${steps.length})';
}
