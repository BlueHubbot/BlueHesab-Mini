// T-085: the storage port of `transactions` (DATA_MODEL §5; ADR-0003) and
// its in-memory adapter (tests; the web demo keeps no finance data in a
// file, ADR-0009). The SQLite adapter is `sqlite_transaction_repository.dart`;
// both pass the same test suite.
// T-094: `restore`, the undo of a user delete (MVP_SCOPE F06; DD-08, I-06).
// T-095: `update`, the edit of a visible row (MVP_SCOPE F06).

import 'transaction.dart';
import 'transaction_query.dart';

/// Reads and writes `transactions` rows. Callers check I-04 with
/// [checkTransactionAccounts] before [insert]; the adapters check the shape
/// ([checkTransactionShape]) themselves.
abstract interface class TransactionRepository {
  /// Stores [transaction]. Throws [TransactionRuleException] (and stores
  /// nothing) when its shape breaks a rule.
  Future<void> insert(Transaction transaction);

  /// The row with [id], deleted or not; `null` when there is none.
  Future<Transaction?> byId(String id);

  /// Rows that are not deleted (I-06) and touch [accountId], as the
  /// account or as a transfer's destination, in [compareTransactionOrder].
  Future<List<Transaction>> listForAccount(String accountId);

  /// Marks the row deleted at [at] (UTC millis text) without removing it
  /// (I-06). A second call, or an unknown [id], changes nothing.
  Future<void> softDelete(String id, String at);

  /// T-094: makes the row visible again when its `deleted_at` is exactly
  /// [deletedAt] (the stamp of the delete being undone), setting
  /// `updated_at` to [at]. Returns whether a row changed; a row that is not
  /// deleted, was deleted at another instant, or does not exist (purged) is
  /// left as it is.
  Future<bool> restore(String id,
      {required String deletedAt, required String at});

  /// T-092: at most [limit] rows (> 0) that match [filter], newest first
  /// ([compareNewestFirst]), starting just after [after] when it is given
  /// (F06; RL-02: paging is the data layer's job).
  Future<List<Transaction>> listNewestFirst(
    TransactionFilter filter, {
    required int limit,
    TransactionCursor? after,
  });

  /// T-095: replaces the editable columns (kind, amount, currency, accounts,
  /// category, date, note, note_norm) and `updated_at` of the row
  /// [transaction].id with those of [transaction], only when that row is not
  /// deleted (I-06) and its `updated_at` is exactly [expectedUpdatedAt]
  /// (optimistic: no lost update). id, origin, external_ref, created_at and
  /// deleted_at are never written. Returns whether a row changed. Throws
  /// [TransactionRuleException] (and changes nothing) when the shape breaks
  /// a rule.
  Future<bool> update(Transaction transaction,
      {required String expectedUpdatedAt});
}

/// A [TransactionRepository] kept in memory.
final class InMemoryTransactionRepository implements TransactionRepository {
  final Map<String, Transaction> _rows = <String, Transaction>{};

  /// Every row, deleted or not, in no particular order (read-only; T-087:
  /// the in-memory QuickAdd history reads it).
  Iterable<Transaction> get rows => List<Transaction>.unmodifiable(_rows.values);

  @override
  Future<void> insert(Transaction transaction) async {
    checkTransactionShape(transaction);
    if (_rows.containsKey(transaction.id)) {
      throw StateError('duplicate id ${transaction.id}');
    }
    _rows[transaction.id] = transaction;
  }

  @override
  Future<Transaction?> byId(String id) async => _rows[id];

  @override
  Future<List<Transaction>> listForAccount(String accountId) async {
    final List<Transaction> hits = _rows.values
        .where((Transaction t) =>
            !t.isDeleted &&
            (t.accountId == accountId || t.toAccountId == accountId))
        .toList()
      ..sort(compareTransactionOrder);
    return List<Transaction>.unmodifiable(hits);
  }

  @override
  Future<void> softDelete(String id, String at) async {
    final Transaction? t = _rows[id];
    if (t != null && !t.isDeleted) {
      _rows[id] = t.softDeleted(at);
    }
  }

  @override
  Future<bool> restore(String id,
      {required String deletedAt, required String at}) async {
    final Transaction? t = _rows[id];
    if (t == null || t.deletedAt != deletedAt) {
      return false;
    }
    _rows[id] = t.restored(at);
    return true;
  }

  @override
  Future<List<Transaction>> listNewestFirst(
    TransactionFilter filter, {
    required int limit,
    TransactionCursor? after,
  }) async {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'must be positive');
    }
    final List<Transaction> hits = _rows.values
        .where((Transaction t) =>
            filter.matches(t) && (after == null || after.precedes(t)))
        .toList()
      ..sort(compareNewestFirst);
    return List<Transaction>.unmodifiable(hits.take(limit));
  }

  @override
  Future<bool> update(Transaction transaction,
      {required String expectedUpdatedAt}) async {
    checkTransactionShape(transaction);
    final Transaction? t = _rows[transaction.id];
    if (t == null || t.isDeleted || t.updatedAt != expectedUpdatedAt) {
      return false;
    }
    _rows[t.id] = Transaction(
      id: t.id,
      kind: transaction.kind,
      amount: transaction.amount,
      accountId: transaction.accountId,
      toAccountId: transaction.toAccountId,
      categoryId: transaction.categoryId,
      occurredOn: transaction.occurredOn,
      note: transaction.note,
      noteNorm: transaction.noteNorm,
      origin: t.origin,
      externalRef: t.externalRef,
      createdAt: t.createdAt,
      updatedAt: transaction.updatedAt,
    );
    return true;
  }
}
