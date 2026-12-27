// T-103: the app's descriptor list and registry (MODULE_CONTRACT MDC-A3,
// MDC-T2 at the registry level in the MVP profile, MDC-T7; MG-05).

import 'package:bluehesab_mini/app/module_list.dart';
import 'package:bluehesab_mini/core/modules/module_descriptor.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/features/budget/budget_module.dart';
import 'package:bluehesab_mini/features/budget/budget_schema.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('one descriptor list: budget only (MVP, MODULE_CONTRACT §1)', () {
    expect(appModules, <ModuleDescriptor>[budgetModule]);
    expect(appModuleRegistry.ids, <String>['budget']);
    expect(appModuleRegistry.defaultEnabledIds, <String>['budget']);
  });

  test('schema steps derive from the descriptors (MDC-A3, MG-05)', () {
    expect(appModuleMigrations.map((ModuleMigrations m) => m.moduleId),
        appModuleRegistry.ids);
    expect(appModuleMigrations.single, same(budgetModuleMigrations));
  });

  test('MDC-T2 (MVP profile): modules not in the build leave no trace in '
      'the registry', () {
    final RegExp absent = RegExp(r'^(tasks|health|car|markets|assistant)$');
    expect(appModuleRegistry.ids.where(absent.hasMatch), isEmpty);
    expect(
        appModuleMigrations
            .map((ModuleMigrations m) => m.moduleId)
            .where(absent.hasMatch),
        isEmpty);
    expect(appModuleRegistry.defaultEnabledIds.where(absent.hasMatch),
        isEmpty);
    for (final String id in <String>[
      'tasks',
      'health',
      'car',
      'markets',
      'assistant',
    ]) {
      expect(appModuleRegistry.descriptor(id), isNull, reason: id);
    }
  });

  test('no core id in the module list (ND-02)', () {
    expect(appModuleRegistry.ids.toSet().intersection(coreDestinationIds),
        isEmpty);
  });
}
