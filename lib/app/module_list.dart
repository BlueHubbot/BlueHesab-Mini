// T-102: the one module list of the app (MODULE_CONTRACT MDC-A3; MG-05).
// The core never imports a module (MDC-A2); the app passes this list to the
// database, which runs each module's schema steps after the core steps.
// Removing a module is removing its line here (MDC-T7): the core and the
// rest of storage keep working without it.
//
// For now each entry is only the module's schema steps. Its descriptor
// (routes, contributions, `modules.enabled` default) joins the entry when
// the module registry is built (MDC-A3, later packet; D1, T-102).
//
// Native only in effect: the web demo never opens a database (ADR-0009 §1),
// but this file imports no `dart:io`/drift native code, so it compiles there.

import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/features/budget/budget_schema.dart';

/// The schema steps of every module compiled into this build, in run order.
/// Steps run whether `modules.enabled` lists the module or not (MG-05).
const List<ModuleMigrations> appModuleMigrations = <ModuleMigrations>[
  budgetModuleMigrations,
];
