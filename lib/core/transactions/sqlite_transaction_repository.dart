// T-085: the SQLite adapter of `TransactionRepository` (DATA_MODEL §5
// `transactions`, DD-02; ADR-0003: one writer connection).
//
// Money is stored as canonical decimal TEXT (`BigInt.toString()` of a
// positive amount) and read back with `BigInt.parse`; no arithmetic in SQL
// (§1.3). The table CHECKs and foreign keys stay as the backstop of
// [checkTransactionShape].

import 'package:drift/drift.dart';

import '../balance/home_balance.dart' show DateRange;
import '../money/money.dart';
import '../persistence/app_database.dart';
import 'transaction.dart';
import 'transaction_query.dart';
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

  /// T-094: one guarded UPDATE, so a row deleted at another instant (or
  /// not deleted) is never touched.
  @override
  Future<bool> restore(String id,
      {required String deletedAt, required String at}) async {
    final int changed = await _db.customUpdate(
      'UPDATE transactions SET deleted_at = NULL, updated_at = ? '
      'WHERE id = ? AND deleted_at = ?',
      variables: <Variable<Object>>[
        Variable<String>(at),
        Variable<String>(id),
        Variable<String>(deletedAt),
      ],
    );
    return changed == 1;
  }

  /// T-095: one guarded UPDATE (not deleted, same `updated_at`), so a
  /// concurrent edit or delete is never overwritten.
  @override
  Future<bool> update(Transaction t,
      {required String expectedUpdatedAt}) async {
    checkTransactionShape(t);
    final int changed = await _db.customUpdate(
      'UPDATE transactions SET kind = ?, amount_minor = ?, currency = ?, '
      'account_id = ?, to_account_id = ?, category_id = ?, occurred_on = ?, '
      'note = ?, note_norm = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL AND updated_at = ?',
      variables: <Variable<Object>>[
        Variable<String>(t.kind.code),
        Variable<String>(t.amount.minor.toString()),
        Variable<String>(t.currency.code),
        Variable<String>(t.accountId),
        Variable<String>(t.toAccountId),
        Variable<String>(t.categoryId),
        Variable<String>(t.occurredOn),
        Variable<String>(t.note),
        Variable<String>(t.noteNorm),
        Variable<String>(t.updatedAt),
        Variable<String>(t.id),
        Variable<String>(expectedUpdatedAt),
      ],
    );
    return changed == 1;
  }

  /// T-092: the SQL twin of [TransactionFilter.matches] and
  /// [TransactionCursor.precedes]. Text is matched with `instr` on
  /// `note_norm`, so `%` and `_` are plain characters (3-8, DD-10).
  @override
  Future<List<Transaction>> listNewestFirst(
    TransactionFilter filter, {
    required int limit,
    TransactionCursor? after,
  }) async {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'must be positive');
    }
    final List<String> where = <String>['deleted_at IS NULL'];
    final List<Variable<Object>> vars = <Variable<Object>>[];
    final DateRange? range = filter.range;
    if (range != null) {
      where.add('occurred_on >= ? AND occurred_on <= ?');
      vars
        ..add(Variable<String>(range.from))
        ..add(Variable<String>(range.to));
    }
    final String? accountId = filter.accountId;
    if (accountId != null) {
      where.add('(account_id = ? OR to_account_id = ?)');
      vars
        ..add(Variable<String>(accountId))
        ..add(Variable<String>(accountId));
    }
    final String? categoryId = filter.categoryId;
    if (categoryId != null) {
      where.add('category_id = ?');
      vars.add(Variable<String>(categoryId));
    }
    final TransactionKind? kind = filter.kind;
    if (kind != null) {
      where.add('kind = ?');
      vars.add(Variable<String>(kind.code));
    }
    final String? query = filter.textNorm;
    if (query != null) {
      where.add('note_norm IS NOT NULL AND instr(note_norm, ?) > 0');
      vars.add(Variable<String>(query));
    }
    if (after != null) {
      where.add('(occurred_on < ? OR (occurred_on = ? AND '
          '(created_at < ? OR (created_at = ? AND id < ?))))');
      vars
        ..add(Variable<String>(after.occurredOn))
        ..add(Variable<String>(after.occurredOn))
        ..add(Variable<String>(after.createdAt))
        ..add(Variable<String>(after.createdAt))
        ..add(Variable<String>(after.id));
    }
    vars.add(Variable<int>(limit));
    final List<QueryRow> rows = await _db.customSelect(
      'SELECT $_columns FROM transactions WHERE ${where.join(' AND ')} '
      'ORDER BY occurred_on DESC, created_at DESC, id DESC LIMIT ?',
      variables: vars,
    ).get();
    return List<Transaction>.unmodifiable(rows.map(_transaction));
  }
}
