// T-094: DeleteTransaction and RestoreTransaction on the in-memory and the
// SQLite repository (MVP_SCOPE F06 «حذف با واگرد»; DATA_MODEL DD-07, DD-08;
// I-03, I-06, I-07). Synthetic data only.

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/transactions/account_balance.dart';
import 'package:bluehesab_mini/core/transactions/delete_transaction.dart';
import 'package:bluehesab_mini/core/transactions/list_transactions.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_query.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'list_transactions_test.dart' show seedReferences;
import 'tx_samples.dart';

/// The instants the use-cases see, one per call.
final DateTime deleteTime = DateTime.utc(2026, 12, 23, 6, 0, 0, 125);
const String deleteStamp = '2026-12-23T06:00:00.125Z';
final DateTime restoreTime = DateTime.utc(2026, 12, 23, 6, 0, 3);
const String restoreStamp = '2026-12-23T06:00:03.000Z';

/// A repository whose every call fails (store error).
final class FailingRepository implements TransactionRepository {
  @override
  Future<Transaction?> byId(String id) => throw StateError('store down');

  @override
  Future<void> insert(Transaction transaction) =>
      throw StateError('store down');

  @override
  Future<List<Transaction>> listForAccount(String accountId) =>
      throw StateError('store down');

  @override
  Future<List<Transaction>> listNewestFirst(TransactionFilter filter,
          {required int limit, TransactionCursor? after}) =>
      throw StateError('store down');

  @override
  Future<bool> restore(String id,
          {required String deletedAt, required String at}) =>
      throw StateError('store down');

  @override
  Future<void> softDelete(String id, String at) =>
      throw StateError('store down');

  @override
  Future<bool> update(Transaction transaction,
          {required String expectedUpdatedAt}) =>
      throw StateError('store down');
}

void deleteContract(
  String name,
  Future<(TransactionRepository, Future<void> Function())> Function() open,
) {
  group('DeleteTransaction / RestoreTransaction: $name', () {
    late TransactionRepository repo;
    late Future<void> Function() close;
    late DeleteTransaction delete;
    late RestoreTransaction restore;
    final Account a = sampleAccount('a', opening: 10000);
    final Account b = sampleAccount('b');

    setUp(() async {
      (repo, close) = await open();
      delete = DeleteTransaction(repo, clock: () => deleteTime);
      restore = RestoreTransaction(repo, clock: () => restoreTime);
      await repo.insert(sampleTx('e1', amount: irr(3000), categoryId: 'food'));
      await repo.insert(sampleTx('i1',
          kind: TransactionKind.income,
          amount: irr(7000),
          categoryId: 'salary'));
      await repo.insert(sampleTx('tr',
          kind: TransactionKind.transfer, toAccountId: 'b', amount: irr(4000)));
    });
    tearDown(() => close());

    Future<List<String>> visibleIds() async =>
        (await ListTransactions(repo)(const TransactionFilter(), limit: 100))
            .items
            .map((Transaction t) => t.id)
            .toList();

    Future<BigInt> balance(Account account) async =>
        accountBalance(account, await repo.listForAccount(account.id)).minor;

    test('DD-08/I-06: a delete hides the row everywhere but keeps it',
        () async {
      final Transaction before = (await repo.byId('e1'))!;
      expect(await delete('e1'), const TransactionDeletion('e1', deleteStamp));
      expect(await visibleIds(), isNot(contains('e1')));
      expect((await repo.listForAccount('a')).map((Transaction t) => t.id),
          isNot(contains('e1')));
      final Transaction kept = (await repo.byId('e1'))!;
      expect(kept.deletedAt, deleteStamp);
      expect(kept.updatedAt, deleteStamp);
      expect(kept, before.softDeleted(deleteStamp));
    });

    test('I-07: the balance drops the deleted row and gets it back on undo',
        () async {
      expect(await balance(a), BigInt.from(10000 - 3000 + 7000 - 4000));
      final TransactionDeletion d = (await delete('e1'))!;
      expect(await balance(a), BigInt.from(10000 + 7000 - 4000));
      expect(await restore(d), isTrue);
      expect(await balance(a), BigInt.from(10000 - 3000 + 7000 - 4000));
    });

    test('undo restores the same row; only updated_at changes', () async {
      final Transaction before = (await repo.byId('i1'))!;
      final TransactionDeletion d = (await delete('i1'))!;
      expect(await restore(d), isTrue);
      final Transaction after = (await repo.byId('i1'))!;
      expect(after.deletedAt, isNull);
      expect(after.updatedAt, restoreStamp);
      expect(after, before.restored(restoreStamp));
      expect(await visibleIds(), contains('i1'));
    });

    test('DD-07/I-03: a transfer is one row; both balances move back',
        () async {
      final BigInt total = await balance(a) + await balance(b);
      final TransactionDeletion d = (await delete('tr'))!;
      expect(await balance(b), BigInt.zero);
      expect(await balance(a), BigInt.from(10000 - 3000 + 7000));
      expect(await restore(d), isTrue);
      expect(await balance(b), BigInt.from(4000));
      expect(await balance(a) + await balance(b), total);
    });

    test('a second delete, or an unknown id, changes nothing', () async {
      expect(await delete('e1'), isNotNull);
      final DeleteTransaction later = DeleteTransaction(repo,
          clock: () => deleteTime.add(const Duration(seconds: 1)));
      expect(await later('e1'), isNull);
      expect((await repo.byId('e1'))!.deletedAt, deleteStamp);
      expect(await delete('nope'), isNull);
    });

    test('undo is idempotent', () async {
      final TransactionDeletion d = (await delete('e1'))!;
      expect(await restore(d), isTrue);
      final RestoreTransaction later = RestoreTransaction(repo,
          clock: () => restoreTime.add(const Duration(seconds: 1)));
      expect(await later(d), isTrue);
      expect((await repo.byId('e1'))!.updatedAt, restoreStamp);
    });

    test('undo never brings back a row deleted at another instant', () async {
      // Deleted by another action (e.g. UndoQuickAdd), not by this delete.
      await repo.softDelete('e1', '2026-12-23T05:59:00.000Z');
      expect(await restore(const TransactionDeletion('e1', deleteStamp)),
          isFalse);
      expect((await repo.byId('e1'))!.deletedAt, '2026-12-23T05:59:00.000Z');
      expect(await visibleIds(), isNot(contains('e1')));
    });

    test('delete, undo, delete again: the old deletion cannot undo the new',
        () async {
      final TransactionDeletion first = (await delete('e1'))!;
      expect(await restore(first), isTrue);
      final DeleteTransaction again = DeleteTransaction(repo,
          clock: () => deleteTime.add(const Duration(minutes: 1)));
      final TransactionDeletion second = (await again('e1'))!;
      expect(second.deletedAt, '2026-12-23T06:01:00.125Z');
      expect(await restore(first), isFalse);
      expect(await visibleIds(), isNot(contains('e1')));
      expect(await restore(second), isTrue);
      expect(await visibleIds(), contains('e1'));
    });

    test('undo of a row that no longer exists (purged) is false', () async {
      expect(await restore(const TransactionDeletion('nope', deleteStamp)),
          isFalse);
    });

    test('repository restore reports whether a row changed', () async {
      expect(await repo.restore('e1', deletedAt: deleteStamp, at: restoreStamp),
          isFalse);
      await repo.softDelete('e1', deleteStamp);
      expect(await repo.restore('e1', deletedAt: deleteStamp, at: restoreStamp),
          isTrue);
      expect(await repo.restore('e1', deletedAt: deleteStamp, at: restoreStamp),
          isFalse);
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  deleteContract('memory', () async {
    return (InMemoryTransactionRepository(), () async {});
  });

  deleteContract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await seedReferences(db);
    return (SqliteTransactionRepository(db), db.close);
  });

  test('store failure: undo is false, delete reports the error', () async {
    final FailingRepository failing = FailingRepository();
    expect(
        await RestoreTransaction(failing)(
            const TransactionDeletion('e1', deleteStamp)),
        isFalse);
    await expectLater(DeleteTransaction(failing)('e1'), throwsStateError);
  });
}
