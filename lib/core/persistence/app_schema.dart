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
  Migration(3, _v3),
  Migration(4, _v4),
  Migration(5, _v5),
];

/// T-100: first core step that has `module_schema`; module steps need it.
const int moduleSchemaCoreVersion = 5;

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

// T-085: `categories` and `transactions` with their indexes (DATA_MODEL §5,
// verbatim; DD-02 amount CHECK; DD-04 per-account currency is checked in the
// domain, I-04). Categories are not seeded here: §7 seeds them from the copy
// catalog with ADR-UI-005 icon ids, in a later packet. `idempotency` arrives
// with SaveQuickAdd, the packet that first uses it.
const List<String> _v3 = <String>[
  '''CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('expense','income')),
  name TEXT NOT NULL,
  name_norm TEXT NOT NULL,
  system_key TEXT,
  icon_id TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  archived_at TEXT
)''',
  '''CREATE UNIQUE INDEX ux_categories_active
  ON categories(kind, name_norm) WHERE archived_at IS NULL''',
  '''CREATE TABLE transactions (
  id TEXT PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('expense','income','transfer')),
  amount_minor TEXT NOT NULL
    CHECK (amount_minor GLOB '[1-9]*' AND amount_minor NOT GLOB '*[^0-9]*' AND length(amount_minor) <= 18),
  currency TEXT NOT NULL REFERENCES currencies(code),
  account_id TEXT NOT NULL REFERENCES accounts(id),
  to_account_id TEXT REFERENCES accounts(id),
  category_id TEXT REFERENCES categories(id),
  occurred_on TEXT NOT NULL,
  note TEXT,
  note_norm TEXT,
  origin TEXT NOT NULL DEFAULT 'manual' CHECK (origin IN ('manual','sms','import','assistant')),
  external_ref TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  CHECK ((kind = 'transfer') = (to_account_id IS NOT NULL)),
  CHECK (kind <> 'transfer' OR category_id IS NULL),
  CHECK (to_account_id IS NULL OR to_account_id <> account_id)
)''',
  '''CREATE INDEX ix_tx_date ON transactions(occurred_on) WHERE deleted_at IS NULL''',
  '''CREATE INDEX ix_tx_account_date ON transactions(account_id, occurred_on) WHERE deleted_at IS NULL''',
  '''CREATE INDEX ix_tx_category_date ON transactions(category_id, occurred_on) WHERE deleted_at IS NULL''',
  '''CREATE INDEX ix_tx_external_ref ON transactions(external_ref) WHERE external_ref IS NOT NULL''',
];

// T-086: `idempotency` (DATA_MODEL §5, verbatim; §8). SaveQuickAdd writes the
// record and this row in one transaction, so one `client_request_id` names
// at most one record (I-05).
const List<String> _v4 = <String>[
  '''CREATE TABLE idempotency (
  client_request_id TEXT PRIMARY KEY,
  record_kind TEXT NOT NULL,
  record_id TEXT NOT NULL,
  created_at TEXT NOT NULL
)''',
];

// T-100: `module_schema` (DATA_MODEL §5, verbatim; MG-05; ESC-021 ->
// ADVISOR_REPLY-021 A). One row per applied module step with its checksum,
// like `schema_migrations` for core steps (MG-01); `user_version` stays the
// core version only.
const List<String> _v5 = <String>[
  '''CREATE TABLE module_schema (
  module_id TEXT NOT NULL,
  version INTEGER NOT NULL CHECK (version >= 1),
  applied_at TEXT NOT NULL,
  checksum TEXT NOT NULL,
  PRIMARY KEY (module_id, version)
)''',
];
