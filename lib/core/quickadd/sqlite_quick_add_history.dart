// T-087: the SQLite adapter of `QuickAddHistory` (UI spec 6-4, SD-01…SD-04;
// DATA_MODEL §5 `transactions`, I-06; ADR-0003). Read-only; one query per
// call, served by the partial indexes of §5 (`deleted_at IS NULL`).

import 'package:drift/drift.dart';

import '../persistence/app_database.dart';
import '../transactions/transaction.dart';
import 'quick_add_history.dart';

/// A [QuickAddHistory] over the `transactions` table of [AppDatabase].
final class SqliteQuickAddHistory implements QuickAddHistory {
  SqliteQuickAddHistory(this._db);

  final AppDatabase _db;

  @override
  Future<List<HistoryRow>> newestFirst(
    TransactionKind kind, {
    Set<String>? accountIds,
    String? fromDate,
    String? toDate,
    int? limit,
  }) async {
    if (accountIds != null && accountIds.isEmpty) {
      return const <HistoryRow>[];
    }
    final StringBuffer sql = StringBuffer(
        'SELECT id, account_id, to_account_id, category_id, occurred_on, '
        'created_at FROM transactions WHERE deleted_at IS NULL AND kind = ?');
    final List<Variable<Object>> vars = <Variable<Object>>[
      Variable<String>(kind.code),
    ];
    if (accountIds != null) {
      final List<String> ids = accountIds.toList()..sort();
      final String marks = List<String>.filled(ids.length, '?').join(', ');
      sql.write(' AND account_id IN ($marks)');
      vars.addAll(<Variable<Object>>[
        for (final String id in ids) Variable<String>(id),
      ]);
    }
    if (fromDate != null) {
      sql.write(' AND occurred_on >= ?');
      vars.add(Variable<String>(fromDate));
    }
    if (toDate != null) {
      sql.write(' AND occurred_on <= ?');
      vars.add(Variable<String>(toDate));
    }
    sql.write(' ORDER BY created_at DESC, id DESC');
    if (limit != null) {
      sql.write(' LIMIT ?');
      vars.add(Variable<int>(limit));
    }
    final List<QueryRow> rows =
        await _db.customSelect(sql.toString(), variables: vars).get();
    return List<HistoryRow>.unmodifiable(rows.map((QueryRow r) => HistoryRow(
          id: r.read<String>('id'),
          accountId: r.read<String>('account_id'),
          toAccountId: r.readNullable<String>('to_account_id'),
          categoryId: r.readNullable<String>('category_id'),
          occurredOn: r.read<String>('occurred_on'),
          createdAt: r.read<String>('created_at'),
        )));
  }
}
