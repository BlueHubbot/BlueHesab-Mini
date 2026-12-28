// T-103: the descriptor of one optional module (MODULE_CONTRACT §3, MDC-A3).
//
// §3 is illustrative ("names are the contract; agents refine signatures
// inside their task"). This descriptor carries only what exists today: the
// id, the default enabled state and the schema steps (MG-05). Destination,
// routes and contributions (MDC-A4) join as fields when navigation and the
// Home contributions are built (D1, T-103).
// The core never imports a module (MDC-A2): a module builds its own
// descriptor and the app lists it in `app/module_list.dart`.

import '../persistence/migration.dart';

/// The ids of the always-on core destinations (MODULE_CONTRACT §1, ND-02).
/// They have no descriptor and are never stored in `modules.enabled`.
const Set<String> coreDestinationIds = <String>{
  'home',
  'accounting',
  'reports',
  'settings',
};

/// The ids an optional module may have (MODULE_CONTRACT §1). Adding one
/// needs an ADR (ND-02).
const Set<String> optionalModuleIds = <String>{
  'budget',
  'tasks',
  'health',
  'car',
  'markets',
  'assistant',
};

/// One optional module compiled into the build (MODULE_CONTRACT §3).
final class ModuleDescriptor {
  const ModuleDescriptor({
    required this.id,
    required this.defaultEnabled,
    required this.migrations,
  });

  /// One of [optionalModuleIds].
  final String id;

  /// Whether a first run enables the module (§4; MVP: `budget` = true).
  final bool defaultEnabled;

  /// The module's forward-only schema steps on its own `m_<id>_` tables
  /// (MG-05). They run whether the module is enabled or not.
  final ModuleMigrations migrations;

  /// The module's schema version: its number of steps (MG-05: the module's
  /// version is the highest applied step).
  int get schemaVersion => migrations.steps.length;

  @override
  String toString() => 'ModuleDescriptor($id)';
}
