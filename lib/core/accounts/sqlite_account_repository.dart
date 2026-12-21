// T-082: the SQLite adapter of `AccountRepository` (DATA_MODEL §5
// `accounts`, DD-02; ADR-0003: one writer connection).
//
// Money is stored as canonical decimal TEXT (`BigInt.toString()`: no `+`,
// no leading zero, `-` only when negative) and read back with
// `BigInt.parse`; no arithmetic in SQL (§1.3). The duplicate check and the
// insert run in one transaction on the single writer, and the unique index
// `ux_accounts_active_name` stays as the backstop.

import 'package:drift/drift.dart';

import '../money/money.dart';
import '../persistence/app_database.dart';
import 'account.dart';
import 'account_repository.dart';

/// An [AccountRepository] over the `accounts` table of [AppDatabase].
final class SqliteAccountRepository implements AccountRepository {
  SqliteAccountRepository(this._db);

  final AppDatabase _db;

  static const String _columns = 'id, name, name_norm, kind, currency, '
      'opening_balance_minor, sort_order, created_at, updated_at, '
      'archived_at, deleted_at';

  static Account _account(QueryRow r) {
    final String code = r.read<String>('currency');
    final Currency? currency = Currency.fromCode(code);
    final AccountKind? kind = AccountKind.fromCode(r.read<String>('kind'));
    if (currency == null || kind == null) {
      throw StateError('unknown currency or kind in account row');
    }
    return Account(
      id: r.read<String>('id'),
      name: r.read<String>('name'),
      nameNorm: r.read<String>('name_norm'),
      kind: kind,
      opening:
          Money(BigInt.parse(r.read<String>('opening_balance_minor')), currency),
      sortOrder: r.read<int>('sort_order'),
      createdAt: r.read<String>('created_at'),
      updatedAt: r.read<String>('updated_at'),
      archivedAt: r.readNullable<String>('archived_at'),
      deletedAt: r.readNullable<String>('deleted_at'),
    );
  }

  @override
  Future<void> insert(Account a) => _db.transaction(() async {
        if (a.isActive) {
          final QueryRow? taken = await _db.customSelect(
            'SELECT 1 AS hit FROM accounts WHERE name_norm = ? '
            'AND archived_at IS NULL AND deleted_at IS NULL',
            variables: <Variable<Object>>[Variable<String>(a.nameNorm)],
          ).getSingleOrNull();
          if (taken != null) {
            throw DuplicateAccountNameException(a.nameNorm);
          }
        }
        await _db.customStatement(
          'INSERT INTO accounts ($_columns) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          <Object?>[
            a.id,
            a.name,
            a.nameNorm,
            a.kind.code,
            a.currency.code,
            a.opening.minor.toString(),
            a.sortOrder,
            a.createdAt,
            a.updatedAt,
            a.archivedAt,
            a.deletedAt,
          ],
        );
      });

  @override
  Future<List<Account>> listActive() async {
    final List<QueryRow> rows = await _db
        .customSelect('SELECT $_columns FROM accounts '
            'WHERE archived_at IS NULL AND deleted_at IS NULL '
            'ORDER BY sort_order, created_at, id')
        .get();
    return List<Account>.unmodifiable(rows.map(_account));
  }
}
