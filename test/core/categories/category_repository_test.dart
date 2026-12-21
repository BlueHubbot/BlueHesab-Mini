// T-091: category use-cases and repositories (F05; DATA_MODEL §2, §5, DD-08,
// DD-10). One suite runs on the in-memory and the SQLite repositories;
// restart from the same file on SQLite. Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/categories/category.dart';
import 'package:bluehesab_mini/core/categories/category_repository.dart';
import 'package:bluehesab_mini/core/categories/category_use_cases.dart';
import 'package:bluehesab_mini/core/categories/sqlite_category_repository.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import '../transactions/tx_samples.dart' show sampleAccount, sampleTx;

const String t0 = '2026-12-21T04:00:00.000Z';
const String t1 = '2026-12-21T05:00:00.000Z';
const String t2 = '2026-12-21T06:00:00.000Z';

DateTime Function() clockAt(String instant) => () => DateTime.parse(instant);

Category stored(
  String id,
  String name, {
  CategoryKind kind = CategoryKind.expense,
  String? systemKey,
  int sortOrder = 0,
  String createdAt = t0,
  String? archivedAt,
}) =>
    Category(
      id: id,
      kind: kind,
      name: name,
      nameNorm: name.toLowerCase(),
      systemKey: systemKey,
      iconId: 'icon-a',
      sortOrder: sortOrder,
      createdAt: createdAt,
      updatedAt: createdAt,
      archivedAt: archivedAt,
    );

typedef Repos = (
  CategoryRepository,
  TransactionRepository,
  Future<void> Function()
);

void contract(String name, Future<Repos> Function() open) {
  group('categories: $name', () {
    late CategoryRepository categories;
    late TransactionRepository transactions;
    late Future<void> Function() close;
    late CreateCategory create;
    late EditCategory edit;
    late ArchiveCategory archive;
    setUp(() async {
      (categories, transactions, close) = await open();
      create = CreateCategory(categories, clock: clockAt(t1));
      edit = EditCategory(categories, clock: clockAt(t1));
      archive = ArchiveCategory(categories, clock: clockAt(t1));
    });
    tearDown(() => close());

    Future<List<String>> activeIds(CategoryKind kind) async =>
        (await ListActiveCategories(categories)(kind))
            .map((Category c) => c.id)
            .toList();

    test('create: id, trimmed name, norm, kind, icon, no system_key, equal '
        'times', () async {
      final Category c = await create(
          kind: CategoryKind.income, name: '  Side JOB ', iconId: 'icon-b');
      expect(
          c.id,
          matches(RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(
          c,
          Category(
            id: c.id,
            kind: CategoryKind.income,
            name: 'Side JOB',
            nameNorm: 'side job',
            iconId: 'icon-b',
            createdAt: t1,
            updatedAt: t1,
          ));
      expect(await categories.byId(c.id), c);
    });

    test('create: a blank name and a blank icon id are refused', () async {
      for (final String blank in <String>['', '   ', '\u200C']) {
        await expectLater(
            create(kind: CategoryKind.expense, name: blank, iconId: 'icon-a'),
            throwsA(isA<BlankCategoryNameException>()));
      }
      await expectLater(
          create(kind: CategoryKind.expense, name: 'Food', iconId: ' '),
          throwsArgumentError);
      expect(await activeIds(CategoryKind.expense), isEmpty);
    });

    test('create: the normalised name of an active category of the same kind '
        'is refused (ux_categories_active)', () async {
      // Arabic yeh U+064A and Persian yeh U+06CC are one letter (3-8).
      final Category first = await create(
          kind: CategoryKind.expense, name: 'a\u06CC', iconId: 'icon-a');
      await expectLater(
          create(
              kind: CategoryKind.expense, name: ' A\u064A ', iconId: 'icon-b'),
          throwsA(isA<DuplicateCategoryNameException>()));
      expect(await activeIds(CategoryKind.expense), <String>[first.id]);
    });

    test('create: the same name is allowed in the other kind and after an '
        'archive', () async {
      await categories.insert(stored('old', 'Other', archivedAt: t0));
      final Category expense = await create(
          kind: CategoryKind.expense, name: 'Other', iconId: 'icon-a');
      final Category income = await create(
          kind: CategoryKind.income, name: 'Other', iconId: 'icon-a');
      expect(await activeIds(CategoryKind.expense), <String>[expense.id]);
      expect(await activeIds(CategoryKind.income), <String>[income.id]);
    });

    test('listActive: one kind, by sort_order, created_at, id', () async {
      await categories.insert(stored('d', 'D', sortOrder: 1));
      await categories.insert(stored('c', 'C', createdAt: t1));
      await categories.insert(stored('b', 'B'));
      await categories.insert(stored('a', 'A'));
      await categories.insert(stored('x', 'X', archivedAt: t0));
      await categories.insert(stored('i', 'I', kind: CategoryKind.income));
      expect(await activeIds(CategoryKind.expense), <String>['a', 'b', 'c', 'd']);
      expect(await activeIds(CategoryKind.income), <String>['i']);
    });

    test('edit: name, norm, icon and updated_at change; kind, system_key, '
        'order and created_at do not', () async {
      await categories.insert(stored('a', 'Food',
          kind: CategoryKind.income, systemKey: 'seed-1', sortOrder: 3));
      final Category after =
          await edit(id: 'a', name: '  Eating OUT ', iconId: 'icon-b');
      expect(
          after,
          const Category(
            id: 'a',
            kind: CategoryKind.income,
            name: 'Eating OUT',
            nameNorm: 'eating out',
            systemKey: 'seed-1',
            iconId: 'icon-b',
            sortOrder: 3,
            createdAt: t0,
            updatedAt: t1,
          ));
      expect(await categories.byId('a'), after);
    });

    test('edit: blank and taken names are refused and nothing changes',
        () async {
      final Category before = stored('a', 'Food');
      await categories.insert(before);
      await categories.insert(stored('b', 'Bills'));
      await expectLater(edit(id: 'a', name: ' ', iconId: 'icon-b'),
          throwsA(isA<BlankCategoryNameException>()));
      await expectLater(edit(id: 'a', name: ' BILLS ', iconId: 'icon-b'),
          throwsA(isA<DuplicateCategoryNameException>()));
      expect(await categories.byId('a'), before);
    });

    test('edit: its own name in another case, a name of the other kind and '
        'an archived name are allowed', () async {
      await categories.insert(stored('a', 'Food'));
      await categories.insert(stored('b', 'Gift', kind: CategoryKind.income));
      await categories.insert(stored('c', 'Old', archivedAt: t0));
      for (final String name in <String>['FOOD', 'Gift', 'Old']) {
        expect((await edit(id: 'a', name: name, iconId: 'icon-a')).name, name);
      }
    });

    test('edit: no difference leaves the row, updated_at included', () async {
      final Category before = stored('a', 'Food');
      await categories.insert(before);
      expect(await edit(id: 'a', name: ' Food ', iconId: 'icon-a'), before);
      expect(await categories.byId('a'), before);
    });

    test('edit of an unknown or archived category, archive of an unknown '
        'one: CategoryNotActiveException', () async {
      final Category old = stored('b', 'Old', archivedAt: t0);
      await categories.insert(old);
      for (final String id in <String>['nope', 'b']) {
        await expectLater(edit(id: id, name: 'New', iconId: 'icon-a'),
            throwsA(isA<CategoryNotActiveException>()),
            reason: id);
      }
      await expectLater(
          archive('nope'), throwsA(isA<CategoryNotActiveException>()));
      expect(await categories.byId('nope'), isNull);
      expect(await categories.byId('b'), old);
    });

    test('archive: leaves the active list; the row and the category_id of '
        'its transaction stay (DD-08); a second call changes nothing',
        () async {
      await categories.insert(stored('a', 'Food'));
      await categories.insert(stored('b', 'Bills'));
      final Transaction spent = sampleTx('tx-1', categoryId: 'a');
      await transactions.insert(spent);

      final Category after = await archive('a');
      expect(after, stored('a', 'Food').edited(updatedAt: t1, archivedAt: t1));
      expect(after.isActive, isFalse);
      expect(await activeIds(CategoryKind.expense), <String>['b']);
      expect(await transactions.byId('tx-1'), spent);

      expect(await ArchiveCategory(categories, clock: clockAt(t2))('a'), after);
      expect(await categories.byId('a'), after);
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  contract(
      'in memory',
      () async => (
            InMemoryCategoryRepository(),
            InMemoryTransactionRepository(),
            () async {},
          ));

  contract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await SqliteAccountRepository(db).insert(sampleAccount('a'));
    return (
      SqliteCategoryRepository(db),
      SqliteTransactionRepository(db),
      db.close,
    );
  });

  test('SQLite on a file: rows survive close and reopen', () async {
    final Directory dir =
        Directory.systemTemp.createTempSync('t091_categories_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final File path = File('${dir.path}/app.sqlite');
    final AppDatabase first = openAppDatabase(path);
    final SqliteCategoryRepository before = SqliteCategoryRepository(first);
    final Category created = await CreateCategory(before, clock: clockAt(t0))(
        kind: CategoryKind.expense, name: 'Food', iconId: 'icon-a');
    await before.insert(stored('b', 'Bills'));
    await before.insert(stored('c', 'Old'));
    final Category edited = await EditCategory(before, clock: clockAt(t1))(
        id: 'b', name: 'Utilities', iconId: 'icon-b');
    final Category archived =
        await ArchiveCategory(before, clock: clockAt(t2))('c');
    await first.close();

    final AppDatabase second = openAppDatabase(path);
    final SqliteCategoryRepository after = SqliteCategoryRepository(second);
    expect(await after.byId(created.id), created);
    expect(await after.byId('b'), edited);
    expect(await after.byId('c'), archived);
    expect(await after.listActive(CategoryKind.expense),
        unorderedEquals(<Category>[created, edited]));
    await second.close();
  });
}
