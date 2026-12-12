// T-070: the migrations of the app database (DATA_MODEL §5, §9; ADR-0003).
//
// v1 holds the migration history and `settings` (DATA_MODEL §5, verbatim
// columns). The other §5 tables arrive as new forward-only steps in the
// packets that first use them. Never edit a step once it is released: add a
// new version instead (MG-01; the checksum check refuses an edited step).

import 'migration.dart';

/// Every step of this build, version 1 first.
const List<Migration> appMigrations = <Migration>[
  Migration(1, _v1),
];

const List<String> _v1 = <String>[
  '''CREATE TABLE schema_migrations (
  version INTEGER PRIMARY KEY,
  applied_at TEXT NOT NULL,
  checksum TEXT NOT NULL
)''',
  '''CREATE TABLE settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at TEXT NOT NULL
)''',
];
