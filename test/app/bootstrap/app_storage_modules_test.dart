// T-102: native app storage with the app's module list (MODULE_CONTRACT
// MDC-A3, MDC-T7; DATA_MODEL §9 MG-02 with MG-05; ADR-0003). The directory
// is injected (a temp folder) because `path_provider` has no platform
// channel in `flutter test`. Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/app/bootstrap/app_storage_base.dart';
import 'package:bluehesab_mini/app/bootstrap/app_storage_native.dart';
import 'package:bluehesab_mini/app/module_list.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/persistence/recovery_copy.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/features/budget/budget_limit.dart';
import 'package:bluehesab_mini/features/budget/budget_limit_repository.dart';
import 'package:bluehesab_mini/features/budget/budget_schema.dart';
import 'package:bluehesab_mini/features/budget/sqlite_budget_limit_repository.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t102_storage_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File dbFile() =>
      File('${dir.path}${Platform.pathSeparator}$appDatabaseFileName');

  DateTime fixedNow() => DateTime.utc(2026, 12, 27, 5, 9, 0, 1);
  const String stamp = '20261227T050900001Z';
  final int core = appMigrations.length;

  List<String> recoveryNames() => dir
      .listSync()
      .map((FileSystemEntity e) =>
          e.uri.pathSegments.lastWhere((String s) => s.isNotEmpty))
      .where((String n) => n.contains('.recovery-'))
      .toList()
    ..sort();

  /// What the file holds, read with a module-less connection (I-10: the
  /// `budget` rows are left untouched and unchecked).
  /// `m_budget_limits` first when the table exists, then each
  /// `module_schema` row as `<module> <version>`.
  Future<List<String>> inspect() async {
    final AppDatabase db = openAppDatabase(dbFile());
    final QueryRow t = await db
        .customSelect('SELECT count(*) AS n FROM sqlite_master '
            "WHERE name = 'm_budget_limits'")
        .getSingle();
    final List<QueryRow> rows = await db
        .customSelect('SELECT module_id, version FROM module_schema '
            'ORDER BY module_id, version')
        .get();
    await db.close();
    return <String>[
      if (t.read<int>('n') == 1) 'm_budget_limits',
      for (final QueryRow r in rows)
        '${r.read<String>('module_id')} ${r.read<int>('version')}',
    ];
  }

  /// A current core file that no module step has touched (an install of
  /// the build before T-102), with one setting.
  Future<List<int>> coreOnlyFile() async {
    final AppStorage s = await openNativeAppStorage(() async => dir,
        now: fixedNow, modules: const <ModuleMigrations>[]);
    expect(s.persistent, isTrue);
    await Settings(s.settings).write(SettingsKeys.theme, ThemeChoice.glow);
    await s.close();
    expect(sqliteHeaderUserVersion(dbFile()), core);
    return dbFile().readAsBytesSync();
  }

  final BudgetLimit overall = BudgetLimit(
    id: 'l1',
    limit: Money(BigInt.parse('999999999999999999'), Currency.irr),
    calendar: BudgetCalendar.gregorian,
    validFrom: '2026-12-01',
    createdAt: '2026-12-27T05:00:00.000Z',
  );
  const BudgetLimitKey overallIrr = BudgetLimitKey(currency: Currency.irr);

  test('MDC-A3: the module list holds the budget steps', () {
    expect(appModuleMigrations.map((ModuleMigrations m) => m.moduleId),
        <String>[budgetModuleId]);
    expect(appModuleMigrations.single, same(budgetModuleMigrations));
  });

  test('fresh install: budget step 1 runs with the core steps, no copy; '
      'limits live in the file and survive reopen', () async {
    final AppStorage first =
        await openNativeAppStorage(() async => dir, now: fixedNow);
    expect(first.persistent, isTrue);
    expect(first.openError, isNull);
    expect(first.budgetLimits, isA<SqliteBudgetLimitRepository>());
    await first.budgetLimits!
        .replaceActive(overallIrr, at: overall.createdAt, replacement: overall);
    await first.close();

    final AppStorage second =
        await openNativeAppStorage(() async => dir, now: fixedNow);
    expect(await second.budgetLimits!.listForCurrency(Currency.irr),
        <BudgetLimit>[overall]);
    await second.close();

    expect(recoveryNames(), isEmpty);
    expect(await inspect(), <String>['m_budget_limits', 'budget 1']);
  });

  test('MDC-T7: an empty module list still opens the file; no budget table, '
      'budgetLimits is null', () async {
    final AppStorage s = await openNativeAppStorage(() async => dir,
        now: fixedNow, modules: const <ModuleMigrations>[]);
    expect(s.persistent, isTrue);
    expect(s.openError, isNull);
    expect(s.budgetLimits, isNull);
    await s.close();
    expect(await inspect(), isEmpty);
  });

  test('MG-02 + MG-05: a current file with only the budget step pending is '
      'copied first (copy = pre-open bytes), then migrated; settings kept',
      () async {
    final List<int> before = await coreOnlyFile();
    expect(recoveryNames(), isEmpty);

    final AppStorage s =
        await openNativeAppStorage(() async => dir, now: fixedNow);
    expect(s.persistent, isTrue);
    expect(s.openError, isNull);
    expect(await Settings(s.settings).read(SettingsKeys.theme),
        ThemeChoice.glow);
    expect(await s.budgetLimits!.listForCurrency(Currency.irr), isEmpty);
    await s.close();

    expect(recoveryNames(),
        <String>['$appDatabaseFileName.recovery-v$core-$stamp']);
    expect(File('${dbFile().path}.recovery-v$core-$stamp').readAsBytesSync(),
        before);
    expect(await inspect(), <String>['m_budget_limits', 'budget 1']);

    // A later launch has nothing pending: no new copy.
    final AppStorage again = await openNativeAppStorage(() async => dir,
        now: () => DateTime.utc(2026, 12, 28));
    await again.close();
    expect(recoveryNames(), hasLength(1));
  });

  test('core steps pending as well: one copy only (the header copy), the '
      'budget step runs in the same launch', () async {
    final AppDatabase v4 =
        openAppDatabase(dbFile(), migrations: appMigrations.sublist(0, 4));
    await v4.userVersion();
    await v4.close();

    final AppStorage s =
        await openNativeAppStorage(() async => dir, now: fixedNow);
    expect(s.persistent, isTrue);
    await s.close();
    expect(recoveryNames(),
        <String>['$appDatabaseFileName.recovery-v4-$stamp']);
    expect(await inspect(), <String>['m_budget_limits', 'budget 1']);
  });

  test('a module-only copy that cannot be written stops the open: memory '
      'fallback, file byte for byte unchanged, no module step recorded',
      () async {
    final List<int> before = await coreOnlyFile();
    Directory('${dbFile().path}.recovery-v$core-$stamp').createSync();

    final AppStorage s =
        await openNativeAppStorage(() async => dir, now: fixedNow);
    expect(s.persistent, isFalse);
    expect(s.openError, isA<RecoveryCopyException>());
    expect(s.budgetLimits, isA<InMemoryBudgetLimitRepository>());
    await s.close();

    expect(dbFile().readAsBytesSync(), before);
    expect(await inspect(), isEmpty);
  });

  test('the memory fallback has an empty in-memory budget store', () async {
    final AppStorage s = await openNativeAppStorage(
        () async => throw const FileSystemException('no support directory'));
    expect(s.budgetLimits, isA<InMemoryBudgetLimitRepository>());
    expect(await s.budgetLimits!.listForCurrency(Currency.irr), isEmpty);
  });
}
