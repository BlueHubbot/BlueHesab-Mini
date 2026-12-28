// T-104: one sum of income or expense over a date range, shared by the Home
// balance card (GetHomeBalance month rows, HM-03 / SC-05) and the
// `monthSpending` widget (GetMonthSpending, HM-04), so both show the same
// number for the same period and currency (DATA_MODEL DD-06, DD-07, DD-08;
// I-01, I-03, I-06, I-08).
//
// Counted: non-deleted rows of [kind] in [range] and [currency], whatever
// the account's status (DD-06: archived accounts keep their history and
// appear in reports). Transfers are never income or expense (DD-07, I-03).
// The range is the caller's (calendar layer, I-08).

import '../money/money.dart';
import '../transactions/transaction.dart';
import '../transactions/transaction_query.dart';
import '../transactions/transaction_repository.dart';
import 'home_balance.dart' show DateRange;

/// Rows read per repository call while summing.
const int periodSumPageSize = 200;

/// Σ amount (`BigInt`, minor units) of the non-deleted [kind] rows of
/// [range] in [currency]. Throws [ArgumentError] for a transfer [kind].
Future<BigInt> sumInPeriod(
  TransactionRepository transactions, {
  required DateRange range,
  required TransactionKind kind,
  required Currency currency,
}) async {
  if (kind == TransactionKind.transfer) {
    throw ArgumentError.value(kind, 'kind', 'transfers are never summed');
  }
  final TransactionFilter filter = TransactionFilter(range: range, kind: kind);
  BigInt sum = BigInt.zero;
  TransactionCursor? after;
  while (true) {
    final List<Transaction> rows = await transactions.listNewestFirst(filter,
        limit: periodSumPageSize, after: after);
    for (final Transaction t in rows) {
      if (t.kind == kind && !t.isDeleted && t.currency == currency) {
        sum += t.amount.minor;
      }
    }
    if (rows.length < periodSumPageSize) {
      return sum;
    }
    after = TransactionCursor.after(rows.last);
  }
}
