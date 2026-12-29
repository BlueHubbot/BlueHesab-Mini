// T-105: the modules' enabled state at app start (MODULE_CONTRACT §4:
// "First run writes defaults from the registry (`defaultEnabled`)"; DATA_MODEL
// §6 `modules.enabled`; T-103 handoff next step 2).
//
// - Runs on the app's settings store before the first frame, after storage is
//   open (the database file, or memory on web / after an open error,
//   ADR-0009 §1, MG-03).
// - Writes `modules.enabled` only when the row is missing; a stored value,
//   valid or not, is never changed (DATA_MODEL §6; I-10).
// - A failure to read or write the row never stops the app: the state then
//   reads as the registry defaults (the same answer `ModuleEnablement`
//   gives for a missing row), and the next start tries again.
// - Platform-neutral: no `dart:io` or drift native import, so the web demo
//   compiles it.

import 'package:bluehesab_mini/core/modules/module_enablement.dart';
import 'package:bluehesab_mini/core/modules/module_registry.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';

/// Builds the [ModuleEnablement] of [registry] on [store] and writes the
/// first-run defaults when `modules.enabled` is missing (MODULE_CONTRACT
/// §4). [clock] gives `updated_at` (tests); default: now.
Future<ModuleEnablement> startModules(
  SettingsStore store,
  ModuleRegistry registry, {
  DateTime Function()? clock,
}) async {
  final ModuleEnablement modules =
      ModuleEnablement(registry, Settings(store, clock: clock));
  try {
    await modules.ensureDefaults();
  } on Object catch (_) {
    // No telemetry and no error page here: reads fall back to the registry
    // defaults, and the next start writes them.
  }
  return modules;
}
