// T-101: the schema steps of the `budget` module (DATA_MODEL §5, MG-05;
// ESC-021 -> ADVISOR_REPLY-021 A, Action 3; MODULE_CONTRACT §5).
//
// The module owns `m_budget_limits`; the core runs these steps through
// `ModuleMigrations` and records each in `module_schema`, but never imports
// this file (MDC-T7). Steps are forward-only: once a build ships a step,
// never edit it, add the next one.

import 'package:bluehesab_mini/core/persistence/migration.dart';

/// The module id, as in the module list (MODULE_CONTRACT).
const String budgetModuleId = 'budget';

/// Step 1: `m_budget_limits`, DATA_MODEL §5 verbatim (comments dropped).
const List<String> _step1 = <String>[
  '''CREATE TABLE m_budget_limits (
  id TEXT PRIMARY KEY,
  scope TEXT NOT NULL CHECK (scope IN ('overall','category')),
  category_id TEXT REFERENCES categories(id),
  currency TEXT NOT NULL REFERENCES currencies(code),
  limit_minor TEXT NOT NULL CHECK (limit_minor GLOB '[1-9]*' AND limit_minor NOT GLOB '*[^0-9]*' AND length(limit_minor) <= 18),
  calendar TEXT NOT NULL CHECK (calendar IN ('jalali','gregorian')),
  valid_from TEXT NOT NULL,
  superseded_at TEXT,
  created_at TEXT NOT NULL,
  CHECK ((scope = 'category') = (category_id IS NOT NULL))
)''',
];

/// The schema steps of the `budget` module, for the app's module list.
const ModuleMigrations budgetModuleMigrations = ModuleMigrations(
  budgetModuleId,
  <Migration>[Migration(1, _step1)],
);
