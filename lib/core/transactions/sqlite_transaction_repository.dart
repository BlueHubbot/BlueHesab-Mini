// T-085: the SQLite adapter of `TransactionRepository` (DATA_MODEL §5
// `transactions`, DD-02; ADR-0003: one writer connection).
//
// Money is stored as canonical decimal TEXT (`BigInt.toString()` of a
// positive amount) and read back with `BigInt.parse`; no arithmetic in SQL
// (§1.3). The table CHECKs and foreign keys stay as the backstop of
// [checkTransactionShape].

import 'package:drift/drift.dart';

import '../money/money.dart';
import '../persistence/app_database.dart';
import 'transaction.dart';
import 'transaction_repository.dart';

/// A [TransactionRepository] over the `transactions` table of [AppDatabase].
final class SqliteTransactionRepository implements TransactionRepository {
  SqliteTransactionRepository(this._db);

  final AppDatabase _db;

  static const String _columns = 'id, kind, amount_minor, currency, '
      'account_id, to_account_id, category_id, occurred_on, note, note_norm, '
      'origin, external_ref, created_at, updated_at, deleted_at';

  static Transaction _transaction(QueryRow r) {
    final Currency? currency = Currency.fromCode(r.read<String>('currency'));
    final TransactionKind? kind =
        TransactionKind.fromCode(r.read<String>('kind'));
    final TransactionOrigin? origin =
        TransactionOrigin.fromCode(r.read<String>('origin'));
    if (currency == null || kind == null || origin == null) {
      throw StateError('unknown currency, kind or origin in transaction row');
    }
    return Transaction(
      id: r.read<String>('id'),
      kind: kind,
      amount: Money(BigInt.parse(r.read<String>('amount_minor')), currency),
      accountId: r.read<String>('account_id'),
      toAccountId: r.readNullable<String>('to_account_id'),
      categoryId: r.readNullable<String>('category_id'),
      occurredOn: r.read<String>('occurred_on'),
      note: r.readNullable<String>('note'),
      noteNorm: r.readNullable<String>('note_norm'),
      origin: origin,
      externalRef: r.readNullable<String>('external_ref'),
      createdAt: r.read<String>('created_at'),
      updatedAt: r.read<String>('updated_at'),
      deletedAt: r.readNullable<String>('deleted_at'),
    );
  }

  @override
  Future<void> insert(Transaction t) async {
    checkTransactionShape(t);
    await _db.customStatement(
      'INSERT INTO transactions ($_columns) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>[
        t.id,
        t.kind.code,
        t.amount.minor.toString(),
        t.currency.code,
        t.accountId,
        t.toAccountId,
        t.categoryId,
        t.occurredOn,
        t.note,
        t.noteNorm,
        t.origin.code,
        t.externalRef,
        t.createdAt,
        t.updatedAt,
        t.deletedAt,
      ],
    );
  }

  @override
  Future<Transaction?> byId(String id) async {
    final QueryRow? row = await _db.customSelect(
      'SELECT $_columns FROM transactions WHERE id = ?',
      variables: <Variable<Object>>[Variable<String>(id)],
    ).getSingleOrNull();
    return row == null ? null : _transaction(row);
  }

  @override
  Future<List<Transaction>> listForAccount(String accountId) async {
    final List<QueryRow> rows = await _db.customSelect(
      'SELECT $_columns FROM transactions '
      'WHERE deleted_at IS NULL AND (account_id = ? OR to_account_id = ?) '
      'ORDER BY occurred_on, created_at, id',
      variables: <Variable<Object>>[
        Variable<String>(accountId),
        Variable<String>(accountId),
      ],
    ).get();
    return List<Transaction>.unmodifiable(rows.map(_transaction));
  }

  @override
  Future<void> softDelete(String id, String at) => _db.customStatement(
        'UPDATE transactions SET deleted_at = ?, updated_at = ? '
        'WHERE id = ? AND deleted_at IS NULL',
        <Object?>[at, at, id],
      );
}
