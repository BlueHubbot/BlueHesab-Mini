// T-103: the registry of the modules compiled into the build (MODULE_CONTRACT
// MDC-A3, §3). The core discovers modules only through it; it is built from
// the descriptor list in `app/module_list.dart` and never from a hand-written
// list elsewhere (MDC-A4). An empty registry is valid: the finance core works
// with every optional module off (MDC-A6, MDC-T7).

import '../persistence/migration.dart';
import 'module_descriptor.dart';

/// A descriptor list the registry does not accept.
final class ModuleRegistryException implements Exception {
  const ModuleRegistryException(this.message);

  final String message;

  @override
  String toString() => 'ModuleRegistryException: $message';
}

/// The validated, ordered set of [ModuleDescriptor]s of this build.
final class ModuleRegistry {
  /// Throws [ModuleRegistryException] for a duplicate id, a core id, an id
  /// outside [optionalModuleIds], or a descriptor whose schema steps belong
  /// to another module id.
  ModuleRegistry(List<ModuleDescriptor> descriptors)
      : descriptors = List<ModuleDescriptor>.unmodifiable(descriptors) {
    final Set<String> seen = <String>{};
    for (final ModuleDescriptor d in descriptors) {
      if (coreDestinationIds.contains(d.id)) {
        throw ModuleRegistryException('${d.id} is a core destination');
      }
      if (!optionalModuleIds.contains(d.id)) {
        throw ModuleRegistryException('${d.id} is not an optional module id');
      }
      if (!seen.add(d.id)) {
        throw ModuleRegistryException('duplicate module id ${d.id}');
      }
      if (d.migrations.moduleId != d.id) {
        throw ModuleRegistryException(
            '${d.id} declares steps of ${d.migrations.moduleId}');
      }
    }
  }

  /// Every module of the build, in list order.
  final List<ModuleDescriptor> descriptors;

  /// The module ids, in list order.
  List<String> get ids =>
      <String>[for (final ModuleDescriptor d in descriptors) d.id];

  /// Whether [id] is a module of this build.
  bool contains(String id) => descriptor(id) != null;

  /// The descriptor of [id], or null when the build has no such module.
  ModuleDescriptor? descriptor(String id) {
    for (final ModuleDescriptor d in descriptors) {
      if (d.id == id) {
        return d;
      }
    }
    return null;
  }

  /// The schema steps of every module, in list order, for the database
  /// (MG-05).
  List<ModuleMigrations> get migrations => <ModuleMigrations>[
        for (final ModuleDescriptor d in descriptors) d.migrations,
      ];

  /// The ids a first run enables (§4 `defaultEnabled`), in list order.
  List<String> get defaultEnabledIds => <String>[
        for (final ModuleDescriptor d in descriptors)
          if (d.defaultEnabled) d.id,
      ];
}
