// T-096: the numbers of the Home widget `monthSpending` (MVP_SCOPE F02;
// UI spec HM-04; DATA_MODEL DD-03, DD-07, DD-08, DD-11; I-01, I-03, I-06,
// I-08). The UI calls [GetMonthSpending], never the repository (CM-01).
//
// Both periods are [DateRange]s from the caller: which days are "this month
// so far" and "the same days of last month" (DD-11 clamping) is calendar
// math and belongs to the central date layer (DT-D; ADR-UI-004). The
// currency is the caller's too (SC-05: one currency, never mixed). The
// percentage is computed with `BigInt` only; the copy of the line (HMX-08)
// is the UI's.

import '../money/money.dart';
import '../transactions/transaction.dart';
import '../transactions/transaction_query.dart';
import '../transactions/transaction_repository.dart';
import 'home_balance.dart' show DateRange;

final BigInt _hundred = BigInt.from(100);

/// DD-11: the integer percentage change of [current] against [previous]:
/// `sign × (2·|Δ|·100 + previous) ÷ (2·previous)` with integer division
/// (round half up on the magnitude). Negative = less, positive = more.
/// `null` when HM-04 hides the line: [previous] is not positive, or the
/// rounded value is 0.
BigInt? monthComparisonPercent(BigInt current, BigInt previous) {
  if (previous <= BigInt.zero) {
    return null;
  }
  final BigInt delta = current - previous;
  final BigInt magnitude = (BigInt.two * delta.abs() * _hundred + previous) ~/
      (BigInt.two * previous);
  if (magnitude == BigInt.zero) {
    return null;
  }
  return delta.isNegative ? -magnitude : magnitude;
}

/// What the `monthSpending` widget shows, as domain values (HM-04).
final class MonthSpending {
  const MonthSpending(this.total, {this.changePercent});

  /// Expense of the current period in the requested currency.
  final Money total;

  /// DD-11 percentage against the previous period; `null` ⇒ no line.
  final BigInt? changePercent;

  @override
  bool operator ==(Object other) =>
      other is MonthSpending &&
      other.total == total &&
      other.changePercent == changePercent;

  @override
  int get hashCode => Object.hash(total, changePercent);

  @override
  String toString() => 'MonthSpending($total, change: $changePercent)';
}

/// Rows read per repository call while summing.
const int monthSpendingPageSize = 200;

/// Computes [MonthSpending] from the transactions (HM-04, DD-11).
final class GetMonthSpending {
  const GetMonthSpending(this._transactions);

  final TransactionRepository _transactions;

  /// [current] is "this month so far" and [previous] "the same days of the
  /// previous month" (or the full previous month for a finished one), as
  /// the date layer defines them (DD-11, I-08). `previous == null` ⇒ no
  /// comparison.
  Future<MonthSpending> call({
    required DateRange current,
    required Currency currency,
    DateRange? previous,
  }) async {
    final BigInt now = await _expense(current, currency);
    final BigInt? before =
        previous == null ? null : await _expense(previous, currency);
    return MonthSpending(
      Money(now, currency),
      changePercent:
          before == null ? null : monthComparisonPercent(now, before),
    );
  }

  /// Σ amount of the non-deleted expense rows of [range] in [currency]
  /// (DD-07: transfers are never expense; DD-08: deleted rows never count;
  /// DD-06: rows of archived accounts do).
  Future<BigInt> _expense(DateRange range, Currency currency) async {
    final TransactionFilter filter =
        TransactionFilter(range: range, kind: TransactionKind.expense);
    BigInt sum = BigInt.zero;
    TransactionCursor? after;
    while (true) {
      final List<Transaction> rows = await _transactions.listNewestFirst(
          filter,
          limit: monthSpendingPageSize,
          after: after);
      for (final Transaction t in rows) {
        if (t.kind == TransactionKind.expense &&
            !t.isDeleted &&
            t.currency == currency) {
          sum += t.amount.minor;
        }
      }
      if (rows.length < monthSpendingPageSize) {
        return sum;
      }
      after = TransactionCursor.after(rows.last);
    }
  }
}
