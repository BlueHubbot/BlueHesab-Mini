// T-086: the storage port of SaveQuickAdd/UndoQuickAdd (DATA_MODEL §5
// `idempotency`, §8; I-05, I-06; ADR-0003) and its in-memory adapter (tests;
// the web demo keeps no finance data in a file, ADR-0009). The SQLite
// adapter is `sqlite_quick_add_store.dart`; both pass the same test suite.

import '../transactions/transaction.dart';
import '../transactions/transaction_repository.dart';

/// `idempotency.record_kind` of a transaction record (DATA_MODEL §5).
const String idempotencyKindTransaction = 'transaction';

/// The disk or the database is full; nothing was written
/// (`QuickAddFailure.storageFull`, QX-16).
final class StorageFullException implements Exception {
  const StorageFullException();

  @override
  String toString() => 'StorageFullException';
}

/// Writes a QuickAdd record together with its `idempotency` row.
abstract interface class QuickAddStore {
  /// The record saved under [clientRequestId], deleted or not; `null` when
  /// the id names none.
  Future<Transaction?> recordFor(String clientRequestId);

  /// In ONE database transaction (§8): when [clientRequestId] already names
  /// a record, returns that record and writes nothing; otherwise stores
  /// [record] and the `idempotency` row (created at [at]) and returns
  /// `null`. On any throw nothing is written; a full store throws
  /// [StorageFullException].
  Future<Transaction?> insertOnce(
      String clientRequestId, Transaction record, String at);

  /// The record with [id], deleted or not; `null` when there is none.
  Future<Transaction?> byId(String id);

  /// Soft-deletes the record [id] at [at] (I-06); a second call changes
  /// nothing.
  Future<void> softDelete(String id, String at);
}

/// A [QuickAddStore] kept in memory, over an [InMemoryTransactionRepository].
final class InMemoryQuickAddStore implements QuickAddStore {
  InMemoryQuickAddStore([InMemoryTransactionRepository? transactions])
      : transactions = transactions ?? InMemoryTransactionRepository();

  /// The rows; exposed so callers can list and sum them.
  final InMemoryTransactionRepository transactions;

  final Map<String, String> _requests = <String, String>{};

  @override
  Future<Transaction?> recordFor(String clientRequestId) async {
    final String? id = _requests[clientRequestId];
    return id == null ? null : transactions.byId(id);
  }

  @override
  Future<Transaction?> insertOnce(
      String clientRequestId, Transaction record, String at) async {
    final String? id = _requests[clientRequestId];
    if (id != null) {
      return transactions.byId(id);
    }
    await transactions.insert(record);
    _requests[clientRequestId] = record.id;
    return null;
  }

  @override
  Future<Transaction?> byId(String id) => transactions.byId(id);

  @override
  Future<void> softDelete(String id, String at) =>
      transactions.softDelete(id, at);
}
