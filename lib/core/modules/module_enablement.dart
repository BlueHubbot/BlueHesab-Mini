// T-103: which modules are enabled (MODULE_CONTRACT §4; DATA_MODEL §6
// `modules.enabled`; DM-03/DM-04 state only).
//
// - The setting holds a JSON array of module ids; core ids are never stored.
// - A missing row, or a value that is not an array of strings, reads as the
//   registry defaults; the row is left unchanged (as every other key).
// - Ids this build does not know are kept on every write and never reported
//   as enabled (DATA_MODEL §6 "never deleted"; I-10): a module that returns
//   in a later build keeps its state.
// - Disable and enable write the setting only: no module data is touched
//   (DM-03, MDC-T3), and module steps run whatever the state (MG-05).
// - Changes are emitted on [ModuleEnablement.changes]; no restart (DM-04).

import 'dart:async';

import '../settings/setting_key.dart';
import '../settings/settings.dart';
import 'module_descriptor.dart';
import 'module_registry.dart';

/// The stored key of the enabled modules (DATA_MODEL §6).
const String modulesEnabledKeyName = 'modules.enabled';

/// Reads and writes the enabled modules of a [ModuleRegistry].
final class ModuleEnablement {
  ModuleEnablement(this._registry, this._settings)
      : _key = StringListSettingKey(
            modulesEnabledKeyName, _registry.defaultEnabledIds);

  final ModuleRegistry _registry;
  final Settings _settings;
  final StringListSettingKey _key;
  final StreamController<List<String>> _changes =
      StreamController<List<String>>.broadcast();

  /// The enabled module ids after each change made through this service,
  /// in registry order.
  Stream<List<String>> get changes => _changes.stream;

  /// The enabled modules of this build, in registry order.
  Future<List<String>> enabled() async {
    final Set<String> stored = (await _settings.read(_key)).toSet();
    return <String>[
      for (final String id in _registry.ids)
        if (stored.contains(id)) id,
    ];
  }

  /// Whether [id] is a module of this build and is enabled.
  Future<bool> isEnabled(String id) async => (await enabled()).contains(id);

  /// First run (§4): writes the registry defaults when the row is missing;
  /// otherwise changes nothing. Returns whether it wrote.
  Future<bool> ensureDefaults() async {
    if (await _settings.isStored(_key)) {
      return false;
    }
    await _settings.write(_key, _registry.defaultEnabledIds);
    return true;
  }

  /// Enables or disables [id] (DM-03/DM-04): writes `modules.enabled` only,
  /// keeping ids this build does not know, then emits the new state.
  /// Throws [ArgumentError] for an id that is not a module of this build
  /// (a core id included).
  Future<void> setEnabled(String id, {required bool enabled}) async {
    if (coreDestinationIds.contains(id) || !_registry.contains(id)) {
      throw ArgumentError.value(id, 'id', 'not a module of this build');
    }
    final List<String> stored = await _settings.read(_key);
    final List<String> next = <String>[
      for (final String s in stored)
        if (s != id && !coreDestinationIds.contains(s)) s,
      if (enabled) id,
    ];
    await _settings.write(_key, next);
    _changes.add(await this.enabled());
  }

  /// Closes [changes].
  Future<void> dispose() => _changes.close();
}
