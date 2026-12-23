// T-095: EditTransaction and TransactionRepository.update on the in-memory
// and the SQLite stores (MVP_SCOPE F06 «ویرایش در فرم کامل»; DATA_MODEL §5,
// DD-07, DD-08, DD-10; I-03, I-04, I-06, I-07; SD-01, SD-03;
// ADVISOR_REPLY-019 / SE-24). Synthetic data only.

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/categories/category.dart';
import 'package:bluehesab_mini/core/categories/category_repository.dart';
import 'package:bluehesab_mini/core/categories/sqlite_category_repository.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/text/search_normalize.dart';
import 'package:bluehesab_mini/core/transactions/account_balance.dart';
import 'package:bluehesab_mini/core/transactions/edit_transaction.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_query.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'tx_samples.dart';

/// The instant the use-case sees.
final DateTime editTime = DateTime.utc(2026, 12, 23, 18, 0, 0, 250);
const String editStamp = '2026-12-23T18:00:00.250Z';
const String archiveStamp = '2026-12-19T05:00:00.000Z';

Category sampleCategory(String id, CategoryKind kind) => Category(
      id: id,
      kind: kind,
      name: id,
      nameNorm: id,
      iconId: 'icon',
      createdAt: t0,
      updatedAt: t0,
    );

/// The three stores one backend gives, and how to close it.
typedef Stores = (
  TransactionRepository,
  AccountRepository,
  CategoryRepository,
  Future<void> Function(),
);

/// Runs [race] (another writer) just before every [update].
final class RacingRepository implements TransactionRepository {
  RacingRepository(this._inner, this.race);

  final TransactionRepository _inner;
  final Future<void> Function() race;

  @override
  Future<Transaction?> byId(String id) => _inner.byId(id);

  @override
  Future<void> insert(Transaction transaction) => _inner.insert(transaction);

  @override
  Future<List<Transaction>> listForAccount(String accountId) =>
      _inner.listForAccount(accountId);

  @override
  Future<List<Transaction>> listNewestFirst(TransactionFilter filter,
          {required int limit, TransactionCursor? after}) =>
      _inner.listNewestFirst(filter, limit: limit, after: after);

  @override
  Future<bool> restore(String id,
          {required String deletedAt, required String at}) =>
      _inner.restore(id, deletedAt: deletedAt, at: at);

  @override
  Future<void> softDelete(String id, String at) => _inner.softDelete(id, at);

  @override
  Future<bool> update(Transaction transaction,
      {required String expectedUpdatedAt}) async {
    await race();
    return _inner.update(transaction, expectedUpdatedAt: expectedUpdatedAt);
  }
}

Matcher throwsRule(String rule) => throwsA(isA<TransactionRuleException>()
    .having((TransactionRuleException e) => e.rule, 'rule', rule));

void editContract(String name, Future<Stores> Function() open) {
  group('EditTransaction: $name', () {
    late TransactionRepository repo;
    late AccountRepository accounts;
    late CategoryRepository categories;
    late Future<void> Function() close;
    late EditTransaction edit;
    final Account a = sampleAccount('a', opening: 10000);
    final Account b = sampleAccount('b');
    final Account c = sampleAccount('c');
    final Account usd = sampleAccount('usd', currency: Currency.usd);

    setUp(() async {
      (repo, accounts, categories, close) = await open();
      for (final Account x in <Account>[a, b, c, usd]) {
        await accounts.insert(x);
      }
      await categories.insert(sampleCategory('food', CategoryKind.expense));
      await categories.insert(sampleCategory('rent', CategoryKind.expense));
      await categories.insert(sampleCategory('old', CategoryKind.expense));
      await categories.insert(sampleCategory('salary', CategoryKind.income));
      await repo.insert(sampleTx('e1',
          amount: irr(3000),
          categoryId: 'food',
          note: 'x',
          noteNorm: normalizeForSearch('x')));
      await repo.insert(sampleTx('tr',
          kind: TransactionKind.transfer, toAccountId: 'b', amount: irr(4000)));
      await repo.insert(sampleTx('ec', accountId: 'c', amount: irr(500)));
      await repo.insert(sampleTx('eo', amount: irr(200), categoryId: 'old'));
      await accounts.archive('c', archiveStamp);
      await categories.archive('old', archiveStamp);
      edit = EditTransaction(repo, accounts, categories, clock: () => editTime);
    });
    tearDown(() => close());

    Future<BigInt> balance(Account account) async =>
        accountBalance(account, await repo.listForAccount(account.id)).minor;

    TransactionChanges e1With({
      TransactionKind kind = TransactionKind.expense,
      int amount = 3000,
      Currency currency = Currency.irr,
      String accountId = 'a',
      String? toAccountId,
      String? categoryId = 'food',
      String date = '2026-12-18',
      String? note = 'x',
    }) =>
        TransactionChanges(
          kind: kind,
          amount: Money(BigInt.from(amount), currency),
          accountId: accountId,
          toAccountId: toAccountId,
          categoryId: categoryId,
          date: date,
          note: note,
        );

    test('fields change; identity kept; note trimmed and normalised (DD-10)',
        () async {
      final EditTransactionResult r = await edit(
          'e1',
          e1With(
              amount: 3500,
              categoryId: 'rent',
              date: '2026-12-20',
              note: '  Coffee  '));
      final Transaction? after = await repo.byId('e1');
      expect(r, isA<TransactionEdited>());
      final TransactionEdited ok = r as TransactionEdited;
      expect(ok.changed, isTrue);
      expect(ok.transaction, after);
      expect(after!.amount, irr(3500));
      expect(after.kind, TransactionKind.expense);
      expect(after.categoryId, 'rent');
      expect(after.occurredOn, '2026-12-20');
      expect(after.note, 'Coffee');
      expect(after.noteNorm, normalizeForSearch('Coffee'));
      expect(after.origin, TransactionOrigin.manual);
      expect(after.createdAt, t0);
      expect(after.updatedAt, editStamp);
      expect(after.deletedAt, isNull);
    });

    test('NT-01: a blank note becomes no note', () async {
      await edit('e1', e1With(note: '   '));
      final Transaction? after = await repo.byId('e1');
      expect(after!.note, isNull);
      expect(after.noteNorm, isNull);
    });

    test('I-07: balances follow the amount and a move to another account',
        () async {
      expect(await balance(a), BigInt.from(2800));
      await edit('e1', e1With(amount: 1000));
      expect(await balance(a), BigInt.from(4800));
      await edit('e1', e1With(amount: 1000, accountId: 'b'));
      expect(await balance(a), BigInt.from(5800));
      expect(await balance(b), BigInt.from(3000));
    });

    test('expense -> income moves the balance the other way', () async {
      await edit('e1',
          e1With(kind: TransactionKind.income, categoryId: 'salary'));
      final Transaction? after = await repo.byId('e1');
      expect(after!.kind, TransactionKind.income);
      expect(await balance(a), BigInt.from(8800));
    });

    test('DD-07/I-03: expense -> transfer is one row without category',
        () async {
      await edit(
          'e1',
          e1With(
              kind: TransactionKind.transfer,
              toAccountId: 'b',
              categoryId: null));
      final Transaction? after = await repo.byId('e1');
      expect(after!.kind, TransactionKind.transfer);
      expect(after.toAccountId, 'b');
      expect(after.categoryId, isNull);
      expect(await balance(a), BigInt.from(2800));
      expect(await balance(b), BigInt.from(7000));
    });

    test('transfer -> expense clears the destination', () async {
      final EditTransactionResult r = await edit(
          'tr',
          TransactionChanges(
              kind: TransactionKind.expense,
              amount: irr(4000),
              accountId: 'a',
              categoryId: 'food',
              date: '2026-12-18'));
      expect((r as TransactionEdited).changed, isTrue);
      final Transaction? after = await repo.byId('tr');
      expect(after!.toAccountId, isNull);
      expect(after.categoryId, 'food');
      expect(await balance(b), BigInt.zero);
      expect(await balance(a), BigInt.from(2800));
    });

    test('no change: changed is false and nothing is written', () async {
      final Transaction? before = await repo.byId('e1');
      final EditTransactionResult r = await edit('e1', e1With(note: '  x '));
      expect((r as TransactionEdited).changed, isFalse);
      expect(r.transaction, before);
      expect(await repo.byId('e1'), before);
    });

    test('I-06: an unknown or deleted row is notFound and stays as it is',
        () async {
      await repo.softDelete('e1', archiveStamp);
      final Transaction? before = await repo.byId('e1');
      final EditTransactionResult r = await edit('e1', e1With(amount: 1));
      expect((r as TransactionEditFailed).reason,
          EditTransactionFailure.notFound);
      expect(await repo.byId('e1'), before);
      final EditTransactionResult u = await edit('zz', e1With());
      expect((u as TransactionEditFailed).reason,
          EditTransactionFailure.notFound);
    });

    test('SD-01/SD-03: a new account must be active; a kept one may be archived',
        () async {
      final Transaction? before = await repo.byId('e1');
      for (final String id in <String>['c', 'nope']) {
        final EditTransactionResult r =
            await edit('e1', e1With(accountId: id));
        expect((r as TransactionEditFailed).reason,
            EditTransactionFailure.accountMissing);
      }
      final EditTransactionResult t = await edit(
          'tr',
          TransactionChanges(
              kind: TransactionKind.transfer,
              amount: irr(4000),
              accountId: 'a',
              toAccountId: 'c',
              date: '2026-12-18'));
      expect((t as TransactionEditFailed).reason,
          EditTransactionFailure.accountMissing);
      expect(await repo.byId('e1'), before);

      final EditTransactionResult kept = await edit(
          'ec',
          TransactionChanges(
              kind: TransactionKind.expense,
              amount: irr(500),
              accountId: 'c',
              date: '2026-12-18',
              note: 'fixed'));
      expect((kept as TransactionEdited).changed, isTrue);
      expect((await repo.byId('ec'))!.note, 'fixed');
    });

    test('I-04 and shape errors throw and change nothing', () async {
      final Transaction? e1 = await repo.byId('e1');
      final Transaction? tr = await repo.byId('tr');
      await expectLater(edit('e1', e1With(accountId: 'usd')), throwsRule('I-04'));
      await expectLater(
          edit(
              'tr',
              TransactionChanges(
                  kind: TransactionKind.transfer,
                  amount: irr(4000),
                  accountId: 'a',
                  toAccountId: 'usd',
                  date: '2026-12-18')),
          throwsRule('I-04'));
      await expectLater(
          edit(
              'tr',
              TransactionChanges(
                  kind: TransactionKind.transfer,
                  amount: irr(4000),
                  accountId: 'a',
                  toAccountId: 'a',
                  date: '2026-12-18')),
          throwsRule('I-04'));
      await expectLater(
          edit(
              'e1',
              e1With(
                  kind: TransactionKind.transfer, toAccountId: 'b')),
          throwsRule('DATA_MODEL §5'));
      await expectLater(edit('e1', e1With(amount: 0)), throwsRule('DD-02'));
      await expectLater(
          edit('e1', e1With(date: '2026-02-30')), throwsRule('DT-B'));
      expect(await repo.byId('e1'), e1);
      expect(await repo.byId('tr'), tr);
    });

    test('categories: unknown or other kind throws; archived is accepted',
        () async {
      final Transaction? before = await repo.byId('e1');
      await expectLater(
          edit('e1', e1With(categoryId: 'nope')), throwsRule('DATA_MODEL §5'));
      await expectLater(edit('e1', e1With(categoryId: 'salary')),
          throwsRule('DATA_MODEL §5'));
      expect(await repo.byId('e1'), before);

      final EditTransactionResult toOld =
          await edit('e1', e1With(categoryId: 'old'));
      expect((toOld as TransactionEdited).changed, isTrue);
      expect((await repo.byId('e1'))!.categoryId, 'old');

      final EditTransactionResult keep = await edit(
          'eo',
          TransactionChanges(
              kind: TransactionKind.expense,
              amount: irr(200),
              accountId: 'a',
              categoryId: 'old',
              date: '2026-12-18',
              note: 'kept'));
      expect((keep as TransactionEdited).changed, isTrue);
    });

    test('update is guarded by updated_at and by deletion', () async {
      final Transaction e1 = (await repo.byId('e1'))!;
      final Transaction changed = Transaction(
        id: 'e1',
        kind: TransactionKind.expense,
        amount: irr(9),
        accountId: 'a',
        categoryId: 'food',
        occurredOn: '2026-12-18',
        createdAt: 'ignored',
        updatedAt: editStamp,
        origin: TransactionOrigin.sms,
      );
      expect(await repo.update(changed, expectedUpdatedAt: archiveStamp),
          isFalse);
      expect(await repo.byId('e1'), e1);
      expect(await repo.update(changed, expectedUpdatedAt: t0), isTrue);
      final Transaction after = (await repo.byId('e1'))!;
      expect(after.amount, irr(9));
      expect(after.note, isNull);
      expect(after.origin, TransactionOrigin.manual); // never written
      expect(after.createdAt, t0); // never written
      expect(after.updatedAt, editStamp);

      await repo.softDelete('tr', archiveStamp);
      final Transaction tr = (await repo.byId('tr'))!;
      final Transaction trEdit = Transaction(
        id: 'tr',
        kind: TransactionKind.transfer,
        amount: irr(1),
        accountId: 'a',
        toAccountId: 'b',
        occurredOn: '2026-12-18',
        createdAt: t0,
        updatedAt: editStamp,
      );
      expect(await repo.update(trEdit, expectedUpdatedAt: archiveStamp),
          isFalse);
      expect(await repo.byId('tr'), tr);
    });

    test('a write between read and update: conflict, or notFound if deleted',
        () async {
      final RacingRepository bumping = RacingRepository(repo, () async {
        final Transaction e1 = (await repo.byId('e1'))!;
        await repo.update(
            Transaction(
              id: 'e1',
              kind: e1.kind,
              amount: irr(7),
              accountId: e1.accountId,
              categoryId: e1.categoryId,
              occurredOn: e1.occurredOn,
              createdAt: e1.createdAt,
              updatedAt: archiveStamp,
            ),
            expectedUpdatedAt: e1.updatedAt);
      });
      final EditTransactionResult r = await EditTransaction(
          bumping, accounts, categories,
          clock: () => editTime)('e1', e1With(amount: 1));
      expect((r as TransactionEditFailed).reason,
          EditTransactionFailure.conflict);
      expect((await repo.byId('e1'))!.amount, irr(7));

      final RacingRepository deleting = RacingRepository(
          repo, () => repo.softDelete('tr', archiveStamp));
      final EditTransactionResult d = await EditTransaction(
              deleting, accounts, categories, clock: () => editTime)(
          'tr',
          TransactionChanges(
              kind: TransactionKind.transfer,
              amount: irr(500),
              accountId: 'a',
              toAccountId: 'b',
              date: '2026-12-18'));
      expect((d as TransactionEditFailed).reason,
          EditTransactionFailure.notFound);
      expect((await repo.byId('tr'))!.amount, irr(4000));
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  editContract('memory', () async {
    return (
      InMemoryTransactionRepository(),
      InMemoryAccountRepository(),
      InMemoryCategoryRepository(),
      () async {},
    );
  });

  editContract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    return (
      SqliteTransactionRepository(db),
      SqliteAccountRepository(db),
      SqliteCategoryRepository(db),
      db.close,
    );
  });
}
