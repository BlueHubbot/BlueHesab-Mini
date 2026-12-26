// T-101: `budget` module step 1 (`m_budget_limits`, DATA_MODEL §5; MG-04,
// MG-05; ADVISOR_REPLY-021 Action 3) and one BudgetLimitRepository contract
// suite on the in-memory and the SQLite stores (DD-09). Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/features/budget/budget_limit.dart';
import 'package:bluehesab_mini/features/budget/budget_limit_repository.dart';
import 'package:bluehesab_mini/features/budget/budget_schema.dart';
import 'package:bluehesab_mini/features/budget/sqlite_budget_limit_repository.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import '../../core/persistence/schema_v3_test.dart' show category, masterSchema;
import 'budget_samples.dart';

/// Step 1 checksum, computed independently (Python `hashlib.sha256` of the
/// step's single statement as written in `budget_schema.dart`, which equals
/// the DATA_MODEL §5 DDL with its comments dropped).
const String budgetStep1Checksum =
    '7c01ca488afd29a1f0f5e4c6d310240405ffb544927ef56cf45ff039dccd1f22';

const String a0 = '2026-11-01T06:00:00.000Z';
const String a1 = '2026-11-20T06:00:00.000Z';
const String a2 = '2026-12-05T06:00:00.000Z';

const BudgetLimitKey overallIrr = BudgetLimitKey(currency: Currency.irr);
const BudgetLimitKey foodIrr =
    BudgetLimitKey(currency: Currency.irr, categoryId: 'food');

AppDatabase openBudgetMemory() => openInMemoryAppDatabase(
    modules: const <ModuleMigrations>[budgetModuleMigrations]);

Future<void> seedCategories(AppDatabase db) async {
  await category(db, 'food', 'food');
  await category(db, 'rent', 'rent');
}

typedef Store = (BudgetLimitRepository, Future<void> Function());

void contract(String name, Future<Store> Function() open) {
  group('BudgetLimitRepository: $name', () {
    late BudgetLimitRepository repo;
    late Future<void> Function() close;

    setUp(() async {
      final Store s = await open();
      repo = s.$1;
      close = s.$2;
    });
    tearDown(() => close());

    test('replaceActive stores the first row and stamps nothing', () async {
      final BudgetLimit r1 = limitRow('l1',
          tomans: 1000000, validFrom: '2026-11-01', createdAt: a0);
      expect(await repo.replaceActive(overallIrr, at: a0, replacement: r1),
          isEmpty);
      expect(await repo.activeFor(overallIrr), <BudgetLimit>[r1]);
      expect(await repo.listForCurrency(Currency.irr), <BudgetLimit>[r1]);
    });

    test('DD-09: a change stamps the active row and adds the new one',
        () async {
      final BudgetLimit r1 = limitRow('l1',
          tomans: 1000000, validFrom: '2026-11-01', createdAt: a0);
      final BudgetLimit r2 = limitRow('l2',
          tomans: 1500000, validFrom: '2026-12-01', createdAt: a1);
      await repo.replaceActive(overallIrr, at: a0, replacement: r1);
      final List<BudgetLimit> stamped =
          await repo.replaceActive(overallIrr, at: a1, replacement: r2);
      expect(stamped, <BudgetLimit>[r1.supersede(a1)]);
      expect(await repo.activeFor(overallIrr), <BudgetLimit>[r2]);
      expect(await repo.listForCurrency(Currency.irr),
          unorderedEquals(<BudgetLimit>[r1.supersede(a1), r2]));
    });

    test('remove without replacement stamps only the key\'s active rows',
        () async {
      final BudgetLimit overall = limitRow('l1',
          tomans: 1000000, validFrom: '2026-11-01', createdAt: a0);
      final BudgetLimit food = limitRow('l2',
          tomans: 200000,
          validFrom: '2026-11-01',
          createdAt: a0,
          categoryId: 'food');
      final BudgetLimit usd = limitRow('l3',
          tomans: 5000,
          validFrom: '2026-11-01',
          createdAt: a0,
          currency: Currency.usd);
      await repo.replaceActive(overallIrr, at: a0, replacement: overall);
      await repo.replaceActive(foodIrr, at: a0, replacement: food);
      await repo.replaceActive(const BudgetLimitKey(currency: Currency.usd),
          at: a0, replacement: usd);
      expect(await repo.replaceActive(foodIrr, at: a2),
          <BudgetLimit>[food.supersede(a2)]);
      expect(await repo.activeFor(foodIrr), isEmpty);
      expect(await repo.activeFor(overallIrr), <BudgetLimit>[overall]);
      expect(await repo.listForCurrency(Currency.usd), <BudgetLimit>[usd]);
      expect(await repo.listForCurrency(Currency.irr),
          unorderedEquals(<BudgetLimit>[overall, food.supersede(a2)]));
    });

    test('rule errors throw BudgetRuleException and change nothing', () async {
      final BudgetLimit r1 = limitRow('l1',
          tomans: 1000000, validFrom: '2026-11-01', createdAt: a0);
      await repo.replaceActive(overallIrr, at: a0, replacement: r1);
      final List<BudgetLimit> bad = <BudgetLimit>[
        // another key
        limitRow('x1',
            tomans: 1, validFrom: '2026-12-01', createdAt: a1, categoryId: 'food'),
        // already superseded
        limitRow('x2',
            tomans: 1, validFrom: '2026-12-01', createdAt: a1, supersededAt: a1),
        // not a DT-B date
        limitRow('x3', tomans: 1, validFrom: '2026-02-30', createdAt: a1),
        // duplicate id
        limitRow('l1', tomans: 2, validFrom: '2026-12-01', createdAt: a1),
      ];
      for (final BudgetLimit b in bad) {
        await expectLater(
            repo.replaceActive(overallIrr, at: a1, replacement: b),
            throwsA(isA<BudgetRuleException>()),
            reason: b.id);
      }
      expect(await repo.listForCurrency(Currency.irr), <BudgetLimit>[r1]);
    });

    test('an 18-digit limit round-trips as BigInt', () async {
      final BudgetLimit big = BudgetLimit(
        id: 'big',
        limit: Money(Money.maxAbsMinor, Currency.irr),
        calendar: BudgetCalendar.jalali,
        validFrom: '2026-11-22',
        createdAt: a0,
      );
      await repo.replaceActive(overallIrr, at: a0, replacement: big);
      final List<BudgetLimit> back = await repo.activeFor(overallIrr);
      expect(back, <BudgetLimit>[big]);
      expect(back.single.limit.minor, BigInt.parse('999999999999999999'));
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  contract('in memory',
      () async => (InMemoryBudgetLimitRepository(), () async {}));

  contract('SQLite', () async {
    final AppDatabase db = openBudgetMemory();
    await seedCategories(db);
    return (SqliteBudgetLimitRepository(db), db.close);
  });

  group('budget module step 1 (MG-05)', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('t101_budget_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('one step, id `budget`, checksum pinned', () {
      expect(budgetModuleMigrations.moduleId, 'budget');
      expect(budgetModuleId, 'budget');
      expect(budgetModuleMigrations.steps.map((Migration m) => m.version),
          <int>[1]);
      expect(budgetModuleMigrations.steps.single.checksum, budgetStep1Checksum);
    });

    test('§5 m_budget_limits columns as in DATA_MODEL', () async {
      final AppDatabase db = openBudgetMemory();
      final List<QueryRow> cols =
          await db.customSelect('PRAGMA table_info(m_budget_limits)').get();
      expect(<String>[
        for (final QueryRow r in cols)
          '${r.read<String>('name')} ${r.read<String>('type')} '
              'notnull=${r.read<int>('notnull')} pk=${r.read<int>('pk')}',
      ], <String>[
        'id TEXT notnull=0 pk=1',
        'scope TEXT notnull=1 pk=0',
        'category_id TEXT notnull=0 pk=0',
        'currency TEXT notnull=1 pk=0',
        'limit_minor TEXT notnull=1 pk=0',
        'calendar TEXT notnull=1 pk=0',
        'valid_from TEXT notnull=1 pk=0',
        'superseded_at TEXT notnull=0 pk=0',
        'created_at TEXT notnull=1 pk=0',
      ]);
      expect(await db.moduleVersion(budgetModuleId), 1);
      await db.close();
    });

    test('MG-04: a v5 file without the module and an empty database reach '
        'the same schema; the step is recorded once', () async {
      final File path = File('${dir.path}/app.sqlite');
      final AppDatabase core = openAppDatabase(path);
      await category(core, 'food', 'food');
      expect(
          (await core
                  .customSelect(
                      "SELECT count(*) AS n FROM sqlite_master WHERE name = 'm_budget_limits'")
                  .getSingle())
              .read<int>('n'),
          0);
      await core.close();

      final AppDatabase upgraded = openAppDatabase(path,
          modules: const <ModuleMigrations>[budgetModuleMigrations]);
      final AppDatabase fresh = openBudgetMemory();
      expect(await masterSchema(upgraded), await masterSchema(fresh));
      final List<QueryRow> rows = await upgraded
          .customSelect('SELECT module_id, version, checksum FROM module_schema')
          .get();
      expect(<String>[
        for (final QueryRow r in rows)
          '${r.read<String>('module_id')} ${r.read<int>('version')} '
              '${r.read<String>('checksum')}',
      ], <String>['budget 1 $budgetStep1Checksum']);
      expect(
          (await upgraded
                  .customSelect('SELECT count(*) AS n FROM categories')
                  .getSingle())
              .read<int>('n'),
          1);
      await upgraded.close();
      await fresh.close();

      // A third open finds nothing pending and records nothing new.
      final AppDatabase again = openAppDatabase(path,
          modules: const <ModuleMigrations>[budgetModuleMigrations]);
      expect(await again.moduleVersion(budgetModuleId), 1);
      expect(
          (await again
                  .customSelect('SELECT count(*) AS n FROM module_schema')
                  .getSingle())
              .read<int>('n'),
          1);
      await again.close();
    });

    test('SQLite: an insert the database refuses (unknown category, FK) '
        'stores nothing', () async {
      final AppDatabase db = openBudgetMemory();
      await seedCategories(db);
      final SqliteBudgetLimitRepository repo = SqliteBudgetLimitRepository(db);
      const BudgetLimitKey ghostIrr =
          BudgetLimitKey(currency: Currency.irr, categoryId: 'ghost');
      await expectLater(
          repo.replaceActive(ghostIrr,
              at: a1,
              replacement: limitRow('g1',
                  tomans: 1,
                  validFrom: '2026-12-01',
                  createdAt: a1,
                  categoryId: 'ghost')),
          throwsA(anything));
      expect(await repo.listForCurrency(Currency.irr), isEmpty);
      await db.close();
    });

    test('SQLite replaceActive is atomic: when the insert fails after the '
        'stamp, the stamp is rolled back', () async {
      final AppDatabase db = openBudgetMemory();
      await seedCategories(db);
      final SqliteBudgetLimitRepository repo = SqliteBudgetLimitRepository(db);
      final BudgetLimit food = limitRow('l1',
          tomans: 200000,
          validFrom: '2026-11-01',
          createdAt: a0,
          categoryId: 'food');
      await repo.replaceActive(foodIrr, at: a0, replacement: food);
      // Fault injection (test only): the database refuses the next insert.
      await db.customStatement(
          'CREATE TRIGGER t101_refuse BEFORE INSERT ON m_budget_limits '
          "BEGIN SELECT RAISE(ABORT, 't101 injected'); END");
      await expectLater(
          repo.replaceActive(foodIrr,
              at: a1,
              replacement: limitRow('l2',
                  tomans: 300000,
                  validFrom: '2026-12-01',
                  createdAt: a1,
                  categoryId: 'food')),
          throwsA(anything));
      expect(await repo.activeFor(foodIrr), <BudgetLimit>[food]);
      expect(await repo.listForCurrency(Currency.irr), <BudgetLimit>[food]);
      await db.close();
    });

    test('table CHECKs back the domain checks for raw writes', () async {
      final AppDatabase db = openBudgetMemory();
      await seedCategories(db);
      Future<void> raw(String limitMinor,
              {String scope = 'overall', String? categoryId}) =>
          db.customStatement(
            'INSERT INTO m_budget_limits (id, scope, category_id, currency, '
            'limit_minor, calendar, valid_from, created_at) '
            'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
            <Object?>[
              'r$limitMinor$scope',
              scope,
              categoryId,
              'IRR',
              limitMinor,
              'gregorian',
              '2026-11-01',
              a0,
            ],
          );
      for (final String bad in <String>[
        '0',
        '-5',
        '012',
        '1.5',
        '1000000000000000000', // 19 digits
      ]) {
        await expectLater(raw(bad), throwsA(anything), reason: bad);
      }
      // scope/category_id must agree.
      await expectLater(raw('7', scope: 'category'), throwsA(anything));
      await expectLater(
          raw('8', categoryId: 'food'), throwsA(anything)); // overall + id
      await raw('9');
      await raw('10', scope: 'category', categoryId: 'food');
      expect(
          (await SqliteBudgetLimitRepository(db).listForCurrency(Currency.irr))
              .length,
          2);
      await db.close();
    });

    test('rows survive close and reopen of a file', () async {
      final File path = File('${dir.path}/app.sqlite');
      AppDatabase open() => openAppDatabase(path,
          modules: const <ModuleMigrations>[budgetModuleMigrations]);
      final AppDatabase first = open();
      await seedCategories(first);
      final SqliteBudgetLimitRepository before =
          SqliteBudgetLimitRepository(first);
      final BudgetLimit r1 = limitRow('l1',
          tomans: 1000000, validFrom: '2026-11-01', createdAt: a0);
      final BudgetLimit r2 = limitRow('l2',
          tomans: 1500000,
          validFrom: '2026-12-01',
          createdAt: a1,
          calendar: BudgetCalendar.jalali);
      final BudgetLimit rent = limitRow('l3',
          tomans: 900000,
          validFrom: '2026-11-01',
          createdAt: a0,
          categoryId: 'rent');
      await before.replaceActive(overallIrr, at: a0, replacement: r1);
      await before.replaceActive(overallIrr, at: a1, replacement: r2);
      await before.replaceActive(
          const BudgetLimitKey(currency: Currency.irr, categoryId: 'rent'),
          at: a0,
          replacement: rent);
      await first.close();

      final AppDatabase second = open();
      final SqliteBudgetLimitRepository after =
          SqliteBudgetLimitRepository(second);
      expect(await after.listForCurrency(Currency.irr),
          unorderedEquals(<BudgetLimit>[r1.supersede(a1), r2, rent]));
      expect(await after.activeFor(overallIrr), <BudgetLimit>[r2]);
      await second.close();
    });
  });
}
