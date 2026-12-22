// T-092: the transaction list use-case (MVP_SCOPE F06; RL-01, RL-02;
// AI_TOOL_CONTRACT §3 `list_transactions`: newest first). The UI calls this,
// never the repository (CM-01). Nothing is written.

import 'transaction.dart';
import 'transaction_query.dart';
import 'transaction_repository.dart';

/// The largest page a caller may ask for (a guard against unbounded reads).
const int maxTransactionPageSize = 100;

/// One page of non-deleted transactions under a [TransactionFilter], newest
/// first, with the cursor of the next page.
final class ListTransactions {
  const ListTransactions(this._repository);

  final TransactionRepository _repository;

  /// Throws [ArgumentError] when [limit] is outside
  /// 1…[maxTransactionPageSize].
  Future<TransactionPage> call(
    TransactionFilter filter, {
    required int limit,
    TransactionCursor? after,
  }) async {
    if (limit < 1 || limit > maxTransactionPageSize) {
      throw ArgumentError.value(
          limit, 'limit', 'must be 1…$maxTransactionPageSize');
    }
    final List<Transaction> rows = await _repository
        .listNewestFirst(filter, limit: limit + 1, after: after);
    if (rows.length <= limit) {
      return TransactionPage(List<Transaction>.unmodifiable(rows), null);
    }
    final List<Transaction> items =
        List<Transaction>.unmodifiable(rows.take(limit));
    return TransactionPage(items, TransactionCursor.after(items.last));
  }
}
