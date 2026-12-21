// T-086: the SQLite adapter of `QuickAddStore` (DATA_MODEL §5 `idempotency`,
// §8; I-05; ADR-0003: one writer connection).
//
// The lookup, the transaction row and the idempotency row run inside one
// drift transaction, so a failure at any step leaves neither row. A full
// store is recognised by SQLite's own message for result code 13
// (SQLITE_FULL, "database or disk is full"), so this file needs no
// native-only import (ADR-0009).

import 'package:drift/drift.dart';

import '../persistence/app_database.dart';
import '../transactions/sqlite_transaction_repository.dart';
import '../transactions/transaction.dart';
import 'quick_add_store.dart';

/// SQLite's text for SQLITE_FULL (sqlite3_errstr(13)).
const String _sqliteFullMessage = 'database or disk is full';

/// A [QuickAddStore] over the app database.
final class SqliteQuickAddStore implements QuickAddStore {
  SqliteQuickAddStore(this._db)
      : _transactions = SqliteTransactionRepository(_db);

  final AppDatabase _db;
  final SqliteTransactionRepository _transactions;

  Future<String?> _recordId(String clientRequestId) async {
    final QueryRow? row = await _db.customSelect(
      'SELECT record_id FROM idempotency WHERE client_request_id = ?',
      variables: <Variable<Object>>[Variable<String>(clientRequestId)],
    ).getSingleOrNull();
    return row?.read<String>('record_id');
  }

  @override
  Future<Transaction?> recordFor(String clientRequestId) async {
    final String? id = await _recordId(clientRequestId);
    return id == null ? null : _transactions.byId(id);
  }

  @override
  Future<Transaction?> insertOnce(
      String clientRequestId, Transaction record, String at) async {
    try {
      return await _db.transaction(() async {
        final String? id = await _recordId(clientRequestId);
        if (id != null) {
          return _transactions.byId(id);
        }
        await _transactions.insert(record);
        await _db.customStatement(
          'INSERT INTO idempotency '
          '(client_request_id, record_kind, record_id, created_at) '
          'VALUES (?, ?, ?, ?)',
          <Object?>[clientRequestId, idempotencyKindTransaction, record.id, at],
        );
        return null;
      });
    } on TransactionRuleException {
      rethrow;
    } on Object catch (e) {
      if (e.toString().contains(_sqliteFullMessage)) {
        throw const StorageFullException();
      }
      rethrow;
    }
  }

  @override
  Future<Transaction?> byId(String id) => _transactions.byId(id);

  @override
  Future<void> softDelete(String id, String at) =>
      _transactions.softDelete(id, at);
}
