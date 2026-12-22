// T-092: the query of the transaction list (MVP_SCOPE F06; UI spec 3-8,
// RL-01, RL-02; DATA_MODEL §2, DD-07, DD-08, DD-10; I-06, I-08).
//
// Values only. Both repository adapters use [TransactionFilter.matches] or
// its SQL twin and [TransactionCursor] so that memory and SQLite return the
// same pages. The period is a [DateRange] from the caller: its boundaries
// belong to the calendar layer (I-08; ADR-UI-004).

import '../balance/home_balance.dart' show DateRange;
import '../text/search_normalize.dart';
import 'transaction.dart';

/// The F06 filters. Every filter that is set must hold (AND); an unset one
/// does not filter. Deleted rows never match (DD-08, I-06).
final class TransactionFilter {
  const TransactionFilter({
    this.range,
    this.accountId,
    this.categoryId,
    this.kind,
    this.text,
  });

  /// Both bounds included (I-08).
  final DateRange? range;

  /// Rows of this account and transfers into or out of it.
  final String? accountId;

  /// Rows with this `category_id`; a transfer has none (DD-07).
  final String? categoryId;

  /// Rows of this kind.
  final TransactionKind? kind;

  /// The raw search text, as the user typed it (3-8 normalises it).
  final String? text;

  /// `normalizeForSearch(text)`, or `null` when nothing is left to search.
  String? get textNorm {
    final String? raw = text;
    if (raw == null) {
      return null;
    }
    final String norm = normalizeForSearch(raw);
    return norm.isEmpty ? null : norm;
  }

  /// Whether [t] is listed under this filter.
  bool matches(Transaction t) {
    if (t.isDeleted) {
      return false;
    }
    final DateRange? r = range;
    if (r != null && !r.contains(t.occurredOn)) {
      return false;
    }
    final String? account = accountId;
    if (account != null &&
        t.accountId != account &&
        t.toAccountId != account) {
      return false;
    }
    if (categoryId != null && t.categoryId != categoryId) {
      return false;
    }
    if (kind != null && t.kind != kind) {
      return false;
    }
    final String? query = textNorm;
    if (query != null) {
      final String? note = t.noteNorm;
      if (note == null || !note.contains(query)) {
        return false;
      }
    }
    return true;
  }
}

/// Newest first: the exact reverse of [compareTransactionOrder]
/// (`occurred_on`, `created_at`, `id`; DATA_MODEL §2).
int compareNewestFirst(Transaction a, Transaction b) =>
    compareTransactionOrder(b, a);

/// Where the next page starts: the sort key of the last row of a page
/// (keyset paging, so rows saved meanwhile neither shift nor repeat).
final class TransactionCursor {
  const TransactionCursor(this.occurredOn, this.createdAt, this.id);

  /// The cursor just after [t].
  factory TransactionCursor.after(Transaction t) =>
      TransactionCursor(t.occurredOn, t.createdAt, t.id);

  final String occurredOn;
  final String createdAt;
  final String id;

  /// Whether [t] comes after this cursor in [compareNewestFirst] order,
  /// that is, its key is strictly smaller.
  bool precedes(Transaction t) {
    final int d = t.occurredOn.compareTo(occurredOn);
    if (d != 0) {
      return d < 0;
    }
    final int c = t.createdAt.compareTo(createdAt);
    if (c != 0) {
      return c < 0;
    }
    return t.id.compareTo(id) < 0;
  }

  @override
  bool operator ==(Object other) =>
      other is TransactionCursor &&
      other.occurredOn == occurredOn &&
      other.createdAt == createdAt &&
      other.id == id;

  @override
  int get hashCode => Object.hash(occurredOn, createdAt, id);

  @override
  String toString() => 'TransactionCursor($occurredOn, $createdAt, $id)';
}

/// One page of the list.
final class TransactionPage {
  const TransactionPage(this.items, this.nextCursor);

  /// At most the requested number of rows, newest first.
  final List<Transaction> items;

  /// `null` on the last page.
  final TransactionCursor? nextCursor;
}
