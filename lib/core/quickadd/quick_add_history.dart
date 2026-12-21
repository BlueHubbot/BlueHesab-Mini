// T-087: the read-only history port of GetQuickAddDefaults (UI spec 6-4,
// SD-01…SD-04; DATA_MODEL §5 `transactions`, I-06) and its in-memory
// adapter. The SQLite adapter is `sqlite_quick_add_history.dart`; both pass
// the same test suite. Defaults need no amounts, so the port returns only
// the columns the rules read.

import '../transactions/transaction.dart';
import '../transactions/transaction_repository.dart';

/// The columns of one `transactions` row that SD-02…SD-04 read.
final class HistoryRow {
  const HistoryRow({
    required this.id,
    required this.accountId,
    required this.occurredOn,
    required this.createdAt,
    this.toAccountId,
    this.categoryId,
  });

  final String id;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;

  /// `yyyy-MM-dd` (DT-B).
  final String occurredOn;

  /// UTC millis text; the order of registration.
  final String createdAt;

  @override
  bool operator ==(Object other) =>
      other is HistoryRow &&
      other.id == id &&
      other.accountId == accountId &&
      other.toAccountId == toAccountId &&
      other.categoryId == categoryId &&
      other.occurredOn == occurredOn &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
      id, accountId, toAccountId, categoryId, occurredOn, createdAt);
}

/// Newest first: `created_at` descending, then `id` descending (UUIDv7 is
/// time-ordered, so it breaks ties the same way).
int compareNewestFirst(HistoryRow a, HistoryRow b) {
  final int c = b.createdAt.compareTo(a.createdAt);
  return c != 0 ? c : b.id.compareTo(a.id);
}

/// Reads the transactions that QuickAdd defaults are computed from.
abstract interface class QuickAddHistory {
  /// Non-deleted rows of [kind] (SD-01, I-06), in [compareNewestFirst]
  /// order. Only rows whose `account_id` is in [accountIds] when given, and
  /// whose `occurred_on` lies in [fromDate]…[toDate] (inclusive
  /// `yyyy-MM-dd`) when given; at most [limit] rows when given.
  Future<List<HistoryRow>> newestFirst(
    TransactionKind kind, {
    Set<String>? accountIds,
    String? fromDate,
    String? toDate,
    int? limit,
  });
}

/// A [QuickAddHistory] over an [InMemoryTransactionRepository].
final class InMemoryQuickAddHistory implements QuickAddHistory {
  InMemoryQuickAddHistory(this._transactions);

  final InMemoryTransactionRepository _transactions;

  @override
  Future<List<HistoryRow>> newestFirst(
    TransactionKind kind, {
    Set<String>? accountIds,
    String? fromDate,
    String? toDate,
    int? limit,
  }) async {
    final List<HistoryRow> hits = <HistoryRow>[
      for (final Transaction t in _transactions.rows)
        if (!t.isDeleted &&
            t.kind == kind &&
            (accountIds == null || accountIds.contains(t.accountId)) &&
            (fromDate == null || t.occurredOn.compareTo(fromDate) >= 0) &&
            (toDate == null || t.occurredOn.compareTo(toDate) <= 0))
          HistoryRow(
            id: t.id,
            accountId: t.accountId,
            toAccountId: t.toAccountId,
            categoryId: t.categoryId,
            occurredOn: t.occurredOn,
            createdAt: t.createdAt,
          ),
    ]..sort(compareNewestFirst);
    final List<HistoryRow> out =
        limit == null || hits.length <= limit ? hits : hits.sublist(0, limit);
    return List<HistoryRow>.unmodifiable(out);
  }
}
