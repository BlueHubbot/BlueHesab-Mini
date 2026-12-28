// T-103: the descriptor of the `budget` module (MODULE_CONTRACT §3, §6;
// MDC-A3). MVP: default ON. Its destination, route and Home contributions
// join this descriptor when navigation and Home contributions are built.

import 'package:bluehesab_mini/core/modules/module_descriptor.dart';

import 'budget_schema.dart';

/// The `budget` module, for the app's module list.
const ModuleDescriptor budgetModule = ModuleDescriptor(
  id: budgetModuleId,
  defaultEnabled: true,
  migrations: budgetModuleMigrations,
);
