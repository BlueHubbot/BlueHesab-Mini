// T-102: the one module list of the app (MODULE_CONTRACT MDC-A3; MG-05).
// T-103: the list holds descriptors; the registry, the database's module
// steps and the `modules.enabled` defaults are all built from it.
// The core never imports a module (MDC-A2); adding a module is one
// descriptor in the module plus one line here, and removing it is removing
// its line (MDC-T7): the core and the rest of storage keep working.
//
// Native only in effect for the schema steps: the web demo never opens a
// database (ADR-0009 §1), but this file imports no `dart:io`/drift native
// code, so it compiles there.

import 'package:bluehesab_mini/core/modules/module_descriptor.dart';
import 'package:bluehesab_mini/core/modules/module_registry.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/features/budget/budget_module.dart';

/// Every module compiled into this build, in order.
const List<ModuleDescriptor> appModules = <ModuleDescriptor>[
  budgetModule,
];

/// The registry of [appModules] (MDC-A3).
final ModuleRegistry appModuleRegistry = ModuleRegistry(appModules);

/// The schema steps of every module of [appModules], in run order. Steps
/// run whether `modules.enabled` lists the module or not (MG-05).
final List<ModuleMigrations> appModuleMigrations =
    appModuleRegistry.migrations;
