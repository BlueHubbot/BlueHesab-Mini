// T-087: GetQuickAddDefaults on the in-memory and the SQLite history (UI
// spec 6-4: SD-01…SD-04, SD-06, QT-02, QT-03; TQ-08 vector rows 1–9, 12,
// 13; DATA_MODEL §2, §6, DT-C). Rows 10–11 need the tasks module (not in
// v0.1). Synthetic data only.
// T-093 (ADVISOR_REPLY-019, SE-24): archived categories are never ranked.

import 'dart:io';

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/categories/category.dart';
import 'package:bluehesab_mini/core/categories/category_repository.dart';
import 'package:bluehesab_mini/core/categories/sqlite_category_repository.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/quickadd/quick_add_defaults.dart';
import 'package:bluehesab_mini/core/quickadd/quick_add_history.dart';
import 'package:bluehesab_mini/core/quickadd/sqlite_quick_add_history.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import '../persistence/schema_v3_test.dart' show category;

/// The fixed clock of every case: 2026-12-19 12:00 UTC.
final DateTime now = DateTime.utc(2026, 12, 19, 12);
const String today = '2026-12-19';
String utcDate(DateTime d) => isoDate(d.toUtc());

/// Expense categories `food`, `transport`, `c1`…`c7`; income `salary`.
const List<String> expenseCategories = <String>[
  'food', 'transport', 'c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', //
];

/// Registration instant number [n] (later n ⇒ newer).
String at(int n) =>
    DateTime.utc(2026, 11, 1).add(Duration(minutes: n)).toIso8601String();

Account account(String id, int order,
        {Currency currency = Currency.irr, bool archived = false}) =>
    Account(
      id: id,
      name: id,
      nameNorm: id,
      kind: AccountKind.bank,
      opening: Money(BigInt.zero, currency),
      sortOrder: order,
      createdAt: at(0),
      updatedAt: at(0),
      archivedAt: archived ? at(0) : null,
    );

int _n = 0;

Transaction tx({
  TransactionKind kind = TransactionKind.expense,
  required String accountId,
  String? toAccountId,
  String? categoryId,
  String occurredOn = today,
  required int created,
  Currency currency = Currency.irr,
}) =>
    Transaction(
      id: 'tx-${(_n++).toString().padLeft(4, '0')}',
      kind: kind,
      amount: Money(BigInt.from(1000), currency),
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      occurredOn: occurredOn,
      createdAt: at(created),
      updatedAt: at(created),
    );

/// One store under test.
final class Env {
  Env(this.accounts, this.categories, this.transactions, this.history,
      this.close);

  final AccountRepository accounts;
  final CategoryRepository categories;
  final TransactionRepository transactions;
  final QuickAddHistory history;
  final Future<void> Function() close;
  final Settings settings = Settings(InMemorySettingsStore());

  Future<void> seed(List<Account> as, [List<Transaction> ts = const <Transaction>[]]) async {
    for (final Account a in as) {
      await accounts.insert(a);
    }
    for (final Transaction t in ts) {
      await transactions.insert(t);
    }
  }

  GetQuickAddDefaults get defaults =>
      GetQuickAddDefaults(accounts, categories, history, settings,
          localDate: utcDate);

  /// Archives the seeded category [id] (DD-08: the row stays).
  Future<void> archiveCategory(String id) async {
    await categories.archive(id, at(1000));
  }

  /// Calls twice and checks both answers are equal (SD-01, TQ-08).
  Future<QuickAddDefaults> get(TransactionKind? type) async {
    final QuickAddDefaults first = await defaults(now: now, type: type);
    final QuickAddDefaults second = await defaults(now: now, type: type);
    expect(second, first);
    return first;
  }
}

/// The category [id] of [kind] as a domain value (memory store).
Category categoryValue(String id, {CategoryKind kind = CategoryKind.expense}) =>
    Category(
      id: id,
      kind: kind,
      name: id,
      nameNorm: id,
      iconId: 'icon-x',
      createdAt: at(0),
      updatedAt: at(0),
    );

Future<Env> memoryEnv() async {
  final InMemoryTransactionRepository txs = InMemoryTransactionRepository();
  final InMemoryCategoryRepository categories = InMemoryCategoryRepository();
  for (final String c in expenseCategories) {
    await categories.insert(categoryValue(c));
  }
  await categories.insert(categoryValue('salary', kind: CategoryKind.income));
  return Env(InMemoryAccountRepository(), categories, txs,
      InMemoryQuickAddHistory(txs), () async {});
}

Future<Env> sqliteEnv() async {
  final AppDatabase db = openInMemoryAppDatabase();
  for (final String c in expenseCategories) {
    await category(db, c, c);
  }
  await category(db, 'salary', 'salary', kind: 'income');
  return Env(SqliteAccountRepository(db), SqliteCategoryRepository(db),
      SqliteTransactionRepository(db), SqliteQuickAddHistory(db), db.close);
}

/// Fails any network use (TQ-08: "network blocked").
final class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('network used in GetQuickAddDefaults');
}

const TransactionKind expense = TransactionKind.expense;
const TransactionKind income = TransactionKind.income;
const TransactionKind transfer = TransactionKind.transfer;

void contract(String name, Future<Env> Function() open) {
  group('GetQuickAddDefaults: $name', () {
    late Env e;
    setUp(() async => e = await open());
    tearDown(() => e.close());

    test('TQ-08 row 1: no account ⇒ no account, no category, app currency',
        () async {
      expect(
          await e.get(expense),
          const QuickAddDefaults(
              type: expense, date: today, currency: Currency.irr));
    });

    test('TQ-08 row 2: cash (1), bank (2), no transactions ⇒ cash', () async {
      await e.seed(<Account>[account('cash', 1), account('bank', 2)]);
      final QuickAddDefaults d = await e.get(expense);
      expect(d.accountId, 'cash');
      expect(d.categoryId, isNull);
    });

    test('TQ-08 row 3: newest expense (registration time) on bank ⇒ bank',
        () async {
      await e.seed(<Account>[account('cash', 1), account('bank', 2)], <Transaction>[
        // Registered last, although dated earlier: registration time wins.
        tx(accountId: 'bank', created: 20, occurredOn: '2026-12-01'),
        tx(accountId: 'cash', created: 10, occurredOn: '2026-12-18'),
      ]);
      expect((await e.get(expense)).accountId, 'bank');
    });

    test('TQ-08 row 4: newest expense on an archived account ⇒ cash',
        () async {
      await e.seed(<Account>[
        account('cash', 1),
        account('bank', 2, archived: true),
      ], <Transaction>[
        tx(accountId: 'cash', created: 10),
        tx(accountId: 'bank', created: 20),
      ]);
      expect((await e.get(expense)).accountId, 'cash');
    });

    test('TQ-08 row 5: 5 food and 5 transport, newest transport ⇒ transport',
        () async {
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        for (int i = 0; i < 5; i++)
          tx(accountId: 'cash', categoryId: 'food', created: 10 + i),
        for (int i = 0; i < 5; i++)
          tx(accountId: 'cash', categoryId: 'transport', created: 5 + i * 3),
      ]);
      final QuickAddDefaults d = await e.get(expense);
      expect(d.categoryId, 'transport');
      expect(d.frequentCategoryIds, <String>['transport', 'food']);
    });

    test('TQ-08 row 6: the only food expense is 40 days old ⇒ no category',
        () async {
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        tx(
            accountId: 'cash',
            categoryId: 'food',
            occurredOn: addDays(today, -40),
            created: 10),
      ]);
      final QuickAddDefaults d = await e.get(expense);
      expect(d.categoryId, isNull);
      expect(d.frequentCategoryIds, isEmpty);
    });

    test('TQ-08 row 7: cash and bank, no transfer ⇒ cash to bank', () async {
      await e.seed(<Account>[account('cash', 1), account('bank', 2)]);
      expect(
          await e.get(transfer),
          const QuickAddDefaults(
              type: transfer,
              date: today,
              currency: Currency.irr,
              accountId: 'cash',
              toAccountId: 'bank'));
    });

    test('TQ-08 row 8: last transfer cash → savings ⇒ cash to savings',
        () async {
      await e.seed(<Account>[
        account('cash', 1),
        account('bank', 2),
        account('savings', 3),
      ], <Transaction>[
        tx(kind: transfer, accountId: 'cash', toAccountId: 'bank', created: 10),
        tx(
            kind: transfer,
            accountId: 'cash',
            toAccountId: 'savings',
            created: 20),
      ]);
      final QuickAddDefaults d = await e.get(transfer);
      expect(d.accountId, 'cash');
      expect(d.toAccountId, 'savings');
    });

    test('TQ-08 row 9: one account ⇒ cash, no destination', () async {
      await e.seed(<Account>[account('cash', 1)]);
      final QuickAddDefaults d = await e.get(transfer);
      expect(d.accountId, 'cash');
      expect(d.toAccountId, isNull);
    });

    test('TQ-08 row 12: cash IRR, usd USD, bank IRR ⇒ cash to bank (SD-03)',
        () async {
      await e.seed(<Account>[
        account('cash', 1),
        account('usd', 2, currency: Currency.usd),
        account('bank', 3),
      ]);
      final QuickAddDefaults d = await e.get(transfer);
      expect(d.accountId, 'cash');
      expect(d.toAccountId, 'bank');
    });

    test('TQ-08 row 13: cash IRR and usd USD ⇒ cash, no destination',
        () async {
      await e.seed(<Account>[
        account('cash', 1),
        account('usd', 2, currency: Currency.usd),
      ]);
      final QuickAddDefaults d = await e.get(transfer);
      expect(d.accountId, 'cash');
      expect(d.toAccountId, isNull);
      expect(d.currency, Currency.irr);
    });

    test('SD-01: an undone (soft-deleted) expense is neither the account '
        'nor a counted category', () async {
      await e.seed(<Account>[account('cash', 1), account('bank', 2)], <Transaction>[
        tx(accountId: 'cash', categoryId: 'food', created: 10),
        tx(accountId: 'bank', categoryId: 'transport', created: 20),
        tx(accountId: 'bank', categoryId: 'transport', created: 21),
      ]);
      final List<Transaction> onBank =
          await e.transactions.listForAccount('bank');
      for (final Transaction t in onBank) {
        await e.transactions.softDelete(t.id, at(30));
      }
      final QuickAddDefaults d = await e.get(expense);
      expect(d.accountId, 'cash');
      expect(d.frequentCategoryIds, <String>['food']);
    });

    test('SD-03: the last destination archived since ⇒ first candidate',
        () async {
      await e.seed(<Account>[
        account('cash', 1),
        account('bank', 2),
        account('savings', 3, archived: true),
      ], <Transaction>[
        tx(
            kind: transfer,
            accountId: 'cash',
            toAccountId: 'savings',
            created: 10),
      ]);
      expect((await e.get(transfer)).toAccountId, 'bank');
    });

    test('SD-04 window: today−29 counts; today−30 and tomorrow do not',
        () async {
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        tx(
            accountId: 'cash',
            categoryId: 'food',
            occurredOn: addDays(today, -29),
            created: 1),
        for (int i = 0; i < 3; i++)
          tx(
              accountId: 'cash',
              categoryId: 'transport',
              occurredOn: addDays(today, -30),
              created: 2 + i),
        for (int i = 0; i < 3; i++)
          tx(
              accountId: 'cash',
              categoryId: 'c1',
              occurredOn: addDays(today, 1),
              created: 5 + i),
      ]);
      final QuickAddDefaults d = await e.get(expense);
      expect(d.categoryId, 'food');
      expect(d.frequentCategoryIds, <String>['food']);
    });

    test('SD-04: at most 5 ranked categories; uncategorized is not ranked',
        () async {
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        // c1 ×7 … c7 ×1; plus 9 uncategorized, the most of all.
        for (int c = 1; c <= 7; c++)
          for (int i = 0; i < 8 - c; i++)
            tx(accountId: 'cash', categoryId: 'c$c', created: c * 10 + i),
        for (int i = 0; i < 9; i++) tx(accountId: 'cash', created: 100 + i),
      ]);
      final QuickAddDefaults d = await e.get(expense);
      expect(d.categoryId, 'c1');
      expect(d.frequentCategoryIds, <String>['c1', 'c2', 'c3', 'c4', 'c5']);
    });

    test('SD-02/SD-04 per kind: income reads only income history', () async {
      await e.seed(<Account>[account('cash', 1), account('bank', 2)], <Transaction>[
        tx(accountId: 'bank', categoryId: 'food', created: 30),
        tx(kind: income, accountId: 'cash', categoryId: 'salary', created: 20),
      ]);
      final QuickAddDefaults d = await e.get(income);
      expect(d.accountId, 'cash');
      expect(d.categoryId, 'salary');
    });

    test('QT-02/QT-03: null type ⇒ expense; expense → transfer → expense',
        () async {
      await e.seed(<Account>[account('cash', 1), account('bank', 2)], <Transaction>[
        tx(accountId: 'bank', categoryId: 'food', created: 10),
        tx(kind: transfer, accountId: 'cash', toAccountId: 'bank', created: 20),
      ]);
      final QuickAddDefaults first = await e.get(null);
      expect(first.type, expense);
      expect(first.accountId, 'bank');
      expect(first.categoryId, 'food');
      expect(first.toAccountId, isNull);

      final QuickAddDefaults t = await e.get(transfer);
      expect(t.accountId, 'cash');
      expect(t.toAccountId, 'bank');
      expect(t.categoryId, isNull);
      expect(t.frequentCategoryIds, isEmpty);

      expect(await e.get(expense), first);
    });

    test('SD-06: currency of the account; app default without one', () async {
      await e.settings.write(SettingsKeys.defaultCurrency, Currency.usd);
      expect((await e.get(expense)).currency, Currency.usd);
      await e.seed(<Account>[account('cash', 1)]);
      expect((await e.get(expense)).currency, Currency.irr);
    });

    test('SD-06/DT-C: the date is the local date of now; device zone by '
        'default', () async {
      final GetQuickAddDefaults byZone = GetQuickAddDefaults(
          e.accounts, e.categories, e.history, e.settings,
          localDate: (DateTime _) => '2026-12-20');
      expect((await byZone(now: now)).date, '2026-12-20');
      final GetQuickAddDefaults device = GetQuickAddDefaults(
          e.accounts, e.categories, e.history, e.settings);
      expect((await device(now: now)).date, isoDate(now.toLocal()));
    });

    test('SE-24 a: the top category archived ⇒ the second is the default and '
        'frequent shrinks by one (ADVISOR_REPLY-019)', () async {
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        for (int i = 0; i < 4; i++)
          tx(accountId: 'cash', categoryId: 'food', created: 10 + i),
        for (int i = 0; i < 2; i++)
          tx(accountId: 'cash', categoryId: 'transport', created: 20 + i),
        tx(accountId: 'cash', categoryId: 'c1', created: 30),
      ]);
      expect((await e.get(expense)).frequentCategoryIds,
          <String>['food', 'transport', 'c1']);
      await e.archiveCategory('food');
      final QuickAddDefaults d = await e.get(expense);
      expect(d.categoryId, 'transport');
      expect(d.frequentCategoryIds, <String>['transport', 'c1']);
    });

    test('SE-24 a: an archived category in the top 5 lets the sixth move up',
        () async {
      // food 7, transport 6, c1 5, c2 4, c3 3, c4 2: six ranked categories.
      final List<String> order = <String>[
        'food', 'transport', 'c1', 'c2', 'c3', 'c4', //
      ];
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        for (int k = 0; k < order.length; k++)
          for (int i = 0; i < 7 - k; i++)
            tx(accountId: 'cash', categoryId: order[k], created: 10 * k + i),
      ]);
      expect((await e.get(expense)).frequentCategoryIds,
          <String>['food', 'transport', 'c1', 'c2', 'c3']);
      await e.archiveCategory('c1');
      final QuickAddDefaults d = await e.get(expense);
      expect(d.categoryId, 'food');
      expect(d.frequentCategoryIds,
          <String>['food', 'transport', 'c2', 'c3', 'c4']);
    });

    test('SE-24 b: every category in the window archived ⇒ no category',
        () async {
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        tx(accountId: 'cash', categoryId: 'food', created: 10),
        tx(accountId: 'cash', categoryId: 'transport', created: 11),
        tx(
            kind: income,
            accountId: 'cash',
            categoryId: 'salary',
            created: 12),
      ]);
      await e.archiveCategory('food');
      await e.archiveCategory('transport');
      final QuickAddDefaults d = await e.get(expense);
      expect(d.accountId, 'cash');
      expect(d.categoryId, isNull);
      expect(d.frequentCategoryIds, isEmpty);
      // Income is ranked on its own and is not affected.
      expect((await e.get(income)).categoryId, 'salary');
      await e.archiveCategory('salary');
      expect((await e.get(income)).categoryId, isNull);
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(() => HttpOverrides.global = _NoNetwork());
  tearDownAll(() => HttpOverrides.global = null);

  test('addDays and isoDate cross month and year ends', () {
    expect(addDays('2026-12-19', -29), '2026-11-20');
    expect(addDays('2026-03-01', -1), '2026-02-28');
    expect(addDays('2026-12-31', 1), '2027-01-01');
    expect(isoDate(DateTime.utc(987, 1, 2)), '0987-01-02');
  });

  contract('memory', memoryEnv);
  contract('SQLite', sqliteEnv);
}
