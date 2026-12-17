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
  Migration(2, _v2),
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

// T-082: `currencies` with the DATA_MODEL §7 seeds (DD-01; equal to the
// `Currency` enum, checked by a test) and `accounts` with its unique
// active-name index (§5, verbatim; QX-21). No account is seeded (§7, SD-05).
const List<String> _v2 = <String>[
  '''CREATE TABLE currencies (
  code TEXT PRIMARY KEY,
  minor_digits INTEGER NOT NULL CHECK (minor_digits BETWEEN 0 AND 4)
)''',
  '''INSERT INTO currencies (code, minor_digits) VALUES
  ('IRR', 0), ('USD', 2), ('EUR', 2), ('GBP', 2), ('AED', 2), ('TRY', 2)''',
  '''CREATE TABLE accounts (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  name_norm TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('cash','bank')),
  currency TEXT NOT NULL REFERENCES currencies(code),
  opening_balance_minor TEXT NOT NULL DEFAULT '0'
    CHECK (opening_balance_minor = '0'
        OR (opening_balance_minor GLOB '[1-9]*' AND opening_balance_minor NOT GLOB '*[^0-9]*' AND length(opening_balance_minor) <= 18)
        OR (opening_balance_minor GLOB '-[1-9]*' AND substr(opening_balance_minor, 2) NOT GLOB '*[^0-9]*' AND length(opening_balance_minor) <= 19)),
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  archived_at TEXT,
  deleted_at TEXT
)''',
  '''CREATE UNIQUE INDEX ux_accounts_active_name
  ON accounts(name_norm) WHERE archived_at IS NULL AND deleted_at IS NULL''',
];
