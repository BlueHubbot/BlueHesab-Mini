// T-085: the transaction entity (DATA_MODEL §5 `transactions`; DD-02…DD-04,
// DT-A, DT-B, NT-01; I-01, I-04).
//
// Domain values only. The amount is `Money` (BigInt minor units), always
// positive: the kind gives the direction. [checkTransactionShape] mirrors
// the table CHECKs, so a bad value fails here with a typed error before
// SQLite sees it; [checkTransactionAccounts] is I-04, which the table
// cannot express.

import '../accounts/account.dart';
import '../money/money.dart';

/// `transactions.kind`. A transfer is never income or expense (I-03).
enum TransactionKind {
  expense('expense'),
  income('income'),
  transfer('transfer');

  const TransactionKind(this.code);

  /// The stored value.
  final String code;

  /// The kind stored as [code], or `null` when there is none.
  static TransactionKind? fromCode(String code) {
    for (final TransactionKind k in TransactionKind.values) {
      if (k.code == code) {
        return k;
      }
    }
    return null;
  }
}

/// `transactions.origin` (DATA_MODEL §5). Drafts from SMS or the assistant
/// become rows only after the user confirms them (AGENTS.md).
enum TransactionOrigin {
  manual('manual'),
  sms('sms'),
  imported('import'),
  assistant('assistant');

  const TransactionOrigin(this.code);

  /// The stored value.
  final String code;

  /// The origin stored as [code], or `null` when there is none.
  static TransactionOrigin? fromCode(String code) {
    for (final TransactionOrigin o in TransactionOrigin.values) {
      if (o.code == code) {
        return o;
      }
    }
    return null;
  }
}

/// One row of `transactions`.
final class Transaction {
  const Transaction({
    required this.id,
    required this.kind,
    required this.amount,
    required this.accountId,
    required this.occurredOn,
    required this.createdAt,
    required this.updatedAt,
    this.toAccountId,
    this.categoryId,
    this.note,
    this.noteNorm,
    this.origin = TransactionOrigin.manual,
    this.externalRef,
    this.deletedAt,
  });

  /// UUIDv7 text (DATA_MODEL §2).
  final String id;

  final TransactionKind kind;

  /// Positive; its currency is the transaction currency (DD-04).
  final Money amount;

  /// The account; for a transfer, the source.
  final String accountId;

  /// Transfer only: the destination account.
  final String? toAccountId;

  /// Not for a transfer; `null` means uncategorized.
  final String? categoryId;

  /// Date only, `yyyy-MM-dd`, Gregorian reference (DT-B).
  final String occurredOn;

  /// Trimmed, at most [maxNoteLength] characters (NT-01).
  final String? note;
  final String? noteNorm;

  final TransactionOrigin origin;

  /// A hash only (I-12), e.g. sha256 of a parsed SMS.
  final String? externalRef;

  /// UTC ISO-8601 instants with milliseconds (DT-A).
  final String createdAt;
  final String updatedAt;

  /// Set by a soft delete (I-06); such a row is invisible everywhere.
  final String? deletedAt;

  /// The transaction currency.
  Currency get currency => amount.currency;

  bool get isDeleted => deletedAt != null;

  /// A copy marked deleted at [at] (UTC millis text).
  Transaction softDeleted(String at) => Transaction(
        id: id,
        kind: kind,
        amount: amount,
        accountId: accountId,
        toAccountId: toAccountId,
        categoryId: categoryId,
        occurredOn: occurredOn,
        note: note,
        noteNorm: noteNorm,
        origin: origin,
        externalRef: externalRef,
        createdAt: createdAt,
        updatedAt: at,
        deletedAt: at,
      );

  /// T-094: a copy that is visible again after [restored] at [at] (UTC
  /// millis text): `deleted_at` cleared, `updated_at` = [at].
  Transaction restored(String at) => Transaction(
        id: id,
        kind: kind,
        amount: amount,
        accountId: accountId,
        toAccountId: toAccountId,
        categoryId: categoryId,
        occurredOn: occurredOn,
        note: note,
        noteNorm: noteNorm,
        origin: origin,
        externalRef: externalRef,
        createdAt: createdAt,
        updatedAt: at,
      );

  @override
  bool operator ==(Object other) =>
      other is Transaction &&
      other.id == id &&
      other.kind == kind &&
      other.amount == amount &&
      other.accountId == accountId &&
      other.toAccountId == toAccountId &&
      other.categoryId == categoryId &&
      other.occurredOn == occurredOn &&
      other.note == note &&
      other.noteNorm == noteNorm &&
      other.origin == origin &&
      other.externalRef == externalRef &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(
      id,
      kind,
      amount,
      accountId,
      toAccountId,
      categoryId,
      occurredOn,
      note,
      noteNorm,
      origin,
      externalRef,
      createdAt,
      updatedAt,
      deletedAt);

  @override
  String toString() => 'Transaction($id, ${kind.code}, $amount)';
}

/// NT-01: the longest note, in characters (Unicode scalar values).
const int maxNoteLength = 200;

/// The rule a transaction breaks; [rule] names the DATA_MODEL/spec ID.
final class TransactionRuleException implements Exception {
  const TransactionRuleException(this.rule, this.message);

  /// The rule ID, e.g. `DD-02`.
  final String rule;

  /// What is wrong.
  final String message;

  @override
  String toString() => 'TransactionRuleException($rule): $message';
}

final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

bool _isRealDate(String s) {
  if (!_isoDate.hasMatch(s)) {
    return false;
  }
  final int y = int.parse(s.substring(0, 4));
  final int m = int.parse(s.substring(5, 7));
  final int d = int.parse(s.substring(8, 10));
  final DateTime t = DateTime.utc(y, m, d);
  return t.year == y && t.month == m && t.day == d;
}

/// Throws [TransactionRuleException] when [t] breaks a rule the table
/// CHECKs enforce (DATA_MODEL §5) or DT-B / NT-01.
void checkTransactionShape(Transaction t) {
  if (t.amount.minor <= BigInt.zero) {
    throw const TransactionRuleException('DD-02', 'amount must be positive');
  }
  final bool transfer = t.kind == TransactionKind.transfer;
  if (transfer != (t.toAccountId != null)) {
    throw const TransactionRuleException(
        'DATA_MODEL §5', 'to_account_id is set exactly for a transfer');
  }
  if (transfer && t.categoryId != null) {
    throw const TransactionRuleException(
        'DATA_MODEL §5', 'a transfer has no category');
  }
  if (t.toAccountId != null && t.toAccountId == t.accountId) {
    throw const TransactionRuleException(
        'I-04', 'a transfer needs two different accounts');
  }
  if (!_isRealDate(t.occurredOn)) {
    throw TransactionRuleException(
        'DT-B', 'occurred_on "${t.occurredOn}" is not a yyyy-MM-dd date');
  }
  final String? note = t.note;
  if (note != null &&
      (note != note.trim() ||
          note.isEmpty ||
          note.runes.length > maxNoteLength)) {
    throw const TransactionRuleException(
        'NT-01', 'note must be trimmed, non-empty, at most 200 characters');
  }
  if ((note == null) != (t.noteNorm == null)) {
    throw const TransactionRuleException(
        'DATA_MODEL §5', 'note and note_norm are set together');
  }
}

/// I-04: the transaction currency equals the account currency; a transfer's
/// accounts share it. [from] is the account of [Transaction.accountId] and
/// [to] the account of [Transaction.toAccountId] (transfer only).
void checkTransactionAccounts(Transaction t, Account from, Account? to) {
  if (from.id != t.accountId || to?.id != t.toAccountId) {
    throw ArgumentError('accounts do not match the transaction');
  }
  if (t.currency != from.currency) {
    throw TransactionRuleException('I-04',
        '${t.currency.code} transaction on a ${from.currency.code} account');
  }
  if (to != null && to.currency != from.currency) {
    throw TransactionRuleException('I-04',
        'transfer ${from.currency.code} -> ${to.currency.code} (DD-04, SD-03)');
  }
}

/// Listing order (DATA_MODEL §2): `occurred_on`, then `created_at`, then
/// `id`.
int compareTransactionOrder(Transaction a, Transaction b) {
  final int d = a.occurredOn.compareTo(b.occurredOn);
  if (d != 0) {
    return d;
  }
  final int c = a.createdAt.compareTo(b.createdAt);
  return c != 0 ? c : a.id.compareTo(b.id);
}
