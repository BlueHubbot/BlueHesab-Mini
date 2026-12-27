// T-103: the `budget` descriptor (MODULE_CONTRACT §3, §6) and MDC-T3 at the
// state level: a disable/enable round trip writes only `modules.enabled`
// and leaves `m_budget_limits` identical (DM-03, I-11; MG-05: the steps
// ran whatever the state). Synthetic data only.

import 'package:bluehesab_mini/core/modules/module_descriptor.dart';
import 'package:bluehesab_mini/core/modules/module_enablement.dart';
import 'package:bluehesab_mini/core/modules/module_registry.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/sqlite_settings_store.dart';
import 'package:bluehesab_mini/features/budget/budget_limit.dart';
import 'package:bluehesab_mini/features/budget/budget_module.dart';
import 'package:bluehesab_mini/features/budget/budget_schema.dart';
import 'package:bluehesab_mini/features/budget/sqlite_budget_limit_repository.dart';
import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_test/flutter_test.dart';

import 'budget_limit_store_test.dart'
    show a0, a1, foodIrr, openBudgetMemory, overallIrr, seedCategories;
import 'budget_samples.dart';

void main() {
  test('budget descriptor: id, default ON, its own step list (§6, MG-05)',
      () {
    expect(budgetModule.id, budgetModuleId);
    expect(budgetModule.id, 'budget');
    expect(budgetModule.defaultEnabled, isTrue);
    expect(budgetModule.migrations, same(budgetModuleMigrations));
    expect(budgetModule.schemaVersion, 1);
    expect(ModuleRegistry(const <ModuleDescriptor>[budgetModule]).ids,
        <String>['budget']);
  });

  test('MDC-T3 (state level): m_budget_limits identical across '
      'disable/enable; only modules.enabled changes', () async {
    final AppDatabase db = openBudgetMemory();
    addTearDown(db.close);
    await seedCategories(db);
    final SqliteBudgetLimitRepository repo = SqliteBudgetLimitRepository(db);
    await repo.replaceActive(overallIrr,
        at: a0,
        replacement: limitRow('l1',
            tomans: 1000000, validFrom: '2026-11-01', createdAt: a0));
    await repo.replaceActive(foodIrr,
        at: a1,
        replacement: limitRow('l2',
            tomans: 300000,
            categoryId: 'food',
            validFrom: '2026-11-01',
            createdAt: a1));

    Future<List<String>> dump(String sql) async => <String>[
          for (final QueryRow r in await db.customSelect(sql).get())
            r.data.toString(),
        ];
    const String limitsSql = 'SELECT * FROM m_budget_limits ORDER BY id';
    const String otherSql =
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name";
    final List<String> limitsBefore = await dump(limitsSql);
    final List<String> tablesBefore = await dump(otherSql);
    final List<BudgetLimit> listBefore =
        await repo.listForCurrency(Currency.irr);

    final ModuleEnablement e = ModuleEnablement(
        ModuleRegistry(const <ModuleDescriptor>[budgetModule]),
        Settings(SqliteSettingsStore(db)));
    expect(await e.ensureDefaults(), isTrue);
    await e.setEnabled('budget', enabled: false);
    expect(await e.isEnabled('budget'), isFalse);
    expect(await dump(limitsSql), limitsBefore);
    await e.setEnabled('budget', enabled: true);
    expect(await e.isEnabled('budget'), isTrue);
    await e.dispose();

    expect(limitsBefore, hasLength(2));
    expect(await dump(limitsSql), limitsBefore);
    expect(await dump(otherSql), tablesBefore);
    expect(await repo.listForCurrency(Currency.irr), listBefore);
    expect(await dump('SELECT key FROM settings ORDER BY key'),
        <String>['{key: modules.enabled}']);
  });
}
