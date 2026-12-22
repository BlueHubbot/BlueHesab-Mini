// T-092: one contract suite for the transaction list on the in-memory and
// the SQLite repository (MVP_SCOPE F06; UI spec 3-8, RL-02; DATA_MODEL §2,
// DD-07, DD-08; I-06, I-08). Synthetic data only.

import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart' show DateRange;
import 'package:bluehesab_mini/core/categories/category.dart';
import 'package:bluehesab_mini/core/categories/sqlite_category_repository.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/text/search_normalize.dart';
import 'package:bluehesab_mini/core/transactions/list_transactions.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_query.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'tx_samples.dart';

const String t1 = '2026-12-18T06:00:00.000Z';
const String t2 = '2026-12-18T07:00:00.000Z';

/// A row with [note] and its `normalizeForSearch` form (DD-10).
Transaction noted(String id, String note, {String occurredOn = '2026-12-18'}) =>
    sampleTx(id,
        note: note, noteNorm: normalizeForSearch(note), occurredOn: occurredOn);

/// The fixture of most cases; see the expected orders below.
Future<void> seedRows(TransactionRepository repo) async {
  await repo.insert(sampleTx('e1',
      categoryId: 'food',
      occurredOn: '2026-12-01',
      note: 'Snapp to work',
      noteNorm: normalizeForSearch('Snapp to work')));
  await repo.insert(sampleTx('e2',
      categoryId: 'rent',
      occurredOn: '2026-12-05',
      note: '50%_off',
      noteNorm: normalizeForSearch('50%_off')));
  await repo.insert(sampleTx('i1',
      kind: TransactionKind.income,
      accountId: 'b',
      categoryId: 'salary',
      occurredOn: '2026-12-05',
      createdAt: t1));
  await repo.insert(sampleTx('tr',
      kind: TransactionKind.transfer,
      toAccountId: 'b',
      occurredOn: '2026-12-10'));
  await repo.insert(
      sampleTx('old', categoryId: 'food', occurredOn: '2026-11-30'));
  await repo.insert(
      sampleTx('del', categoryId: 'food', occurredOn: '2026-12-06'));
  await repo.softDelete('del', t2);
}

void listContract(
  String name,
  Future<(TransactionRepository, Future<void> Function())> Function() open,
) {
  group('ListTransactions: $name', () {
    late TransactionRepository repo;
    late ListTransactions list;
    late Future<void> Function() close;
    setUp(() async {
      (repo, close) = await open();
      list = ListTransactions(repo);
    });
    tearDown(() => close());

    Future<List<String>> ids(TransactionFilter filter, {int limit = 100}) async =>
        (await list(filter, limit: limit))
            .items
            .map((Transaction t) => t.id)
            .toList();

    test('newest first (occurred_on, created_at, id desc); deleted rows '
        'never appear (DD-08, I-06)', () async {
      await seedRows(repo);
      expect(await ids(const TransactionFilter()),
          <String>['tr', 'i1', 'e2', 'e1', 'old']);
      expect(await ids(const TransactionFilter(categoryId: 'food')),
          <String>['e1', 'old']);
    });

    test('date range: both bounds included (I-08)', () async {
      await seedRows(repo);
      expect(
          await ids(TransactionFilter(
              range: DateRange('2026-12-01', '2026-12-05'))),
          <String>['i1', 'e2', 'e1']);
      expect(
          await ids(TransactionFilter(
              range: DateRange('2026-12-06', '2026-12-06'))),
          isEmpty);
    });

    test('account: own rows and transfers in or out', () async {
      await seedRows(repo);
      expect(await ids(const TransactionFilter(accountId: 'a')),
          <String>['tr', 'e2', 'e1', 'old']);
      expect(await ids(const TransactionFilter(accountId: 'b')),
          <String>['tr', 'i1']);
      expect(await ids(const TransactionFilter(accountId: 'usd')), isEmpty);
    });

    test('category and kind; a transfer has no category (DD-07)', () async {
      await seedRows(repo);
      expect(await ids(const TransactionFilter(categoryId: 'rent')),
          <String>['e2']);
      expect(
          await ids(const TransactionFilter(kind: TransactionKind.transfer)),
          <String>['tr']);
      expect(await ids(const TransactionFilter(kind: TransactionKind.income)),
          <String>['i1']);
      expect(
          await ids(const TransactionFilter(kind: TransactionKind.expense)),
          <String>['e2', 'e1', 'old']);
    });

    test('filters combine with AND', () async {
      await seedRows(repo);
      expect(
          await ids(TransactionFilter(
              accountId: 'a',
              kind: TransactionKind.expense,
              range: DateRange('2026-12-01', '2026-12-31'))),
          <String>['e2', 'e1']);
      expect(
          await ids(const TransactionFilter(
              accountId: 'b', categoryId: 'food')),
          isEmpty);
    });

    test('search: substring of note_norm after 3-8; % and _ are plain; a '
        'blank query does not filter', () async {
      await seedRows(repo);
      expect(await ids(const TransactionFilter(text: '  SNAPP ')),
          <String>['e1']);
      expect(await ids(const TransactionFilter(text: 'to wo')),
          <String>['e1']);
      expect(await ids(const TransactionFilter(text: '%')), <String>['e2']);
      expect(await ids(const TransactionFilter(text: '_')), <String>['e2']);
      expect(await ids(const TransactionFilter(text: 'zzz')), isEmpty);
      expect(await ids(const TransactionFilter(text: ' \u00A0 ')),
          <String>['tr', 'i1', 'e2', 'e1', 'old']);
      expect(const TransactionFilter(text: ' \u00A0 ').textNorm, isNull);
    });

    test('search: the six 3-8 vectors', () async {
      await repo.insert(noted('kitab', 'کتاب'));
      await repo.insert(noted('ali', 'علی'));
      await repo.insert(noted('num', '123'));
      await repo.insert(noted('mishavad', 'میشود'));
      await repo.insert(noted('salam', 'سلام'));
      await repo.insert(noted('snapp', 'snapp'));
      await repo.insert(sampleTx('bare'));
      expect(await ids(const TransactionFilter(text: '\u0643تاب')),
          <String>['kitab']);
      expect(await ids(const TransactionFilter(text: 'عل\u064A')),
          <String>['ali']);
      expect(await ids(const TransactionFilter(text: '۱۲۳')), <String>['num']);
      expect(await ids(const TransactionFilter(text: '\u0661\u0662\u0663')),
          <String>['num']);
      expect(await ids(const TransactionFilter(text: 'می\u200Cشود')),
          <String>['mishavad']);
      expect(await ids(const TransactionFilter(text: 'س\u064Eلام')),
          <String>['salam']);
      expect(await ids(const TransactionFilter(text: 'Snapp')),
          <String>['snapp']);
    });

    test('paging: every row exactly once, in order, with ties on '
        'occurred_on and created_at; null cursor on the last page', () async {
      for (int i = 1; i <= 7; i++) {
        await repo.insert(sampleTx('p$i'));
      }
      await repo.insert(sampleTx('newer', occurredOn: '2026-12-19'));
      await repo.insert(sampleTx('later', createdAt: t1));
      final List<String> seen = <String>[];
      final List<int> sizes = <int>[];
      TransactionCursor? cursor;
      do {
        final TransactionPage page =
            await list(const TransactionFilter(), limit: 3, after: cursor);
        seen.addAll(page.items.map((Transaction t) => t.id));
        sizes.add(page.items.length);
        cursor = page.nextCursor;
      } while (cursor != null);
      expect(seen, <String>[
        'newer', 'later', 'p7', 'p6', 'p5', 'p4', 'p3', 'p2', 'p1', //
      ]);
      expect(sizes, <int>[3, 3, 3]);

      final TransactionPage whole =
          await list(const TransactionFilter(), limit: 9);
      expect(whole.items.length, 9);
      expect(whole.nextCursor, isNull);
      final TransactionPage first =
          await list(const TransactionFilter(), limit: 8);
      expect(first.nextCursor, TransactionCursor.after(first.items.last));
    });

    test('paging: a row saved between pages neither shifts nor repeats rows',
        () async {
      for (int i = 1; i <= 4; i++) {
        await repo.insert(sampleTx('p$i'));
      }
      final TransactionPage first =
          await list(const TransactionFilter(), limit: 2);
      expect(first.items.map((Transaction t) => t.id), <String>['p4', 'p3']);
      await repo.insert(sampleTx('fresh', occurredOn: '2026-12-20'));
      final TransactionPage second = await list(const TransactionFilter(),
          limit: 2, after: first.nextCursor);
      expect(second.items.map((Transaction t) => t.id), <String>['p2', 'p1']);
      expect(second.nextCursor, isNull);
    });

    test('limit must be 1…100', () async {
      await seedRows(repo);
      await expectLater(list(const TransactionFilter(), limit: 0),
          throwsA(isA<ArgumentError>()));
      await expectLater(
          list(const TransactionFilter(), limit: maxTransactionPageSize + 1),
          throwsA(isA<ArgumentError>()));
      expect(
          (await list(const TransactionFilter(), limit: maxTransactionPageSize))
              .items
              .length,
          5);
      await expectLater(
          repo.listNewestFirst(const TransactionFilter(), limit: 0),
          throwsA(isA<ArgumentError>()));
    });

    test('money survives the list: 18 digits and two-decimal currencies',
        () async {
      await repo.insert(sampleTx('max', amount: Money.rial(Money.maxAbsMinor)));
      await repo.insert(sampleTx('usd1',
          accountId: 'usd', amount: Money(BigInt.from(1999), Currency.usd)));
      final List<Transaction> items =
          (await list(const TransactionFilter(), limit: 10)).items;
      expect(items.map((Transaction t) => t.id), <String>['usd1', 'max']);
      expect(items.last.amount.minor.toString(), '9' * 18);
      expect(items.first.amount, Money(BigInt.from(1999), Currency.usd));
    });
  });
}

Category _category(String id, CategoryKind kind) => Category(
      id: id,
      kind: kind,
      name: id,
      nameNorm: id,
      iconId: 'icon',
      createdAt: t0,
      updatedAt: t0,
    );

Future<void> seedReferences(AppDatabase db) async {
  final SqliteAccountRepository accounts = SqliteAccountRepository(db);
  await accounts.insert(sampleAccount('a'));
  await accounts.insert(sampleAccount('b'));
  await accounts.insert(sampleAccount('usd', currency: Currency.usd));
  final SqliteCategoryRepository categories = SqliteCategoryRepository(db);
  await categories.insert(_category('food', CategoryKind.expense));
  await categories.insert(_category('rent', CategoryKind.expense));
  await categories.insert(_category('salary', CategoryKind.income));
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  listContract('memory', () async {
    return (InMemoryTransactionRepository(), () async {});
  });

  listContract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await seedReferences(db);
    return (SqliteTransactionRepository(db), db.close);
  });

  test('compareNewestFirst is the reverse of compareTransactionOrder', () {
    final List<Transaction> rows = <Transaction>[
      sampleTx('b'),
      sampleTx('a'),
      sampleTx('c', createdAt: t1),
      sampleTx('d', occurredOn: '2026-12-17'),
    ]..sort(compareNewestFirst);
    expect(rows.map((Transaction t) => t.id), <String>['c', 'b', 'a', 'd']);
  });
}
