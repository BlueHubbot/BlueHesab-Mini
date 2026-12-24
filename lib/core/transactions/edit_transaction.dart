// T-095: edit a transaction (MVP_SCOPE F06 «ویرایش در فرم کامل»; DATA_MODEL
// §5, DD-07, DD-08, DD-10; I-03, I-04, I-06, I-07). The UI calls this, never
// the repository (CM-01).
//
// Every rule that holds on insert holds after an edit: the §5 shape
// ([checkTransactionShape]), I-04 ([checkTransactionAccounts]), a category
// of the transaction's own kind. A *new* account must be active (SD-01,
// SD-03); an account the row already references may stay even if it was
// archived since (DD-08 keeps history). Categories are not status-checked
// (ADVISOR_REPLY-019 Decision 2, SE-24). No amount is computed here:
// balances are recomputed from the rows (I-07).

import '../accounts/account.dart';
import '../accounts/account_repository.dart';
import '../accounts/account_use_cases.dart' show utcMillis;
import '../categories/category.dart';
import '../categories/category_repository.dart';
import '../money/money.dart';
import '../text/search_normalize.dart';
import 'transaction.dart';
import 'transaction_repository.dart';

/// The new values of the editable fields of one transaction (the full form
/// in edit mode). A transfer has [toAccountId] and no [categoryId].
final class TransactionChanges {
  const TransactionChanges({
    required this.kind,
    required this.amount,
    required this.accountId,
    required this.date,
    this.toAccountId,
    this.categoryId,
    this.note,
  });

  final TransactionKind kind;

  /// Positive; its currency must be the account currency (I-04).
  final Money amount;

  /// The account; for a transfer, the source.
  final String accountId;

  /// Transfer only: the destination account.
  final String? toAccountId;

  /// Not for a transfer; `null` means uncategorized.
  final String? categoryId;

  /// `yyyy-MM-dd`, Gregorian reference (DT-B).
  final String date;

  /// As typed; trimmed here, blank means no note (NT-01).
  final String? note;
}

/// Why an edit was not applied; nothing changed.
enum EditTransactionFailure {
  /// No such row, or it is deleted (I-06).
  notFound,

  /// A new account does not exist or is not active (SD-01, SD-03).
  accountMissing,

  /// The row changed or was deleted after it was read (optimistic check).
  conflict,
}

/// The outcome of [EditTransaction].
sealed class EditTransactionResult {
  const EditTransactionResult();
}

/// The row as stored after the call.
final class TransactionEdited extends EditTransactionResult {
  const TransactionEdited(this.transaction, {required this.changed});

  final Transaction transaction;

  /// `false` when the changes equal the stored values: nothing was written.
  final bool changed;
}

/// The edit was not applied.
final class TransactionEditFailed extends EditTransactionResult {
  const TransactionEditFailed(this.reason);

  final EditTransactionFailure reason;
}

/// Changes a visible transaction (F06).
final class EditTransaction {
  EditTransaction(
    this._transactions,
    this._accounts,
    this._categories, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TransactionRepository _transactions;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final DateTime Function() _clock;

  /// Applies [changes] to the row [id]. Rule and shape violations throw
  /// [TransactionRuleException] (the form prevents them); store errors are
  /// not caught. Either way nothing changed.
  Future<EditTransactionResult> call(
      String id, TransactionChanges changes) async {
    final Transaction? before = await _transactions.byId(id);
    if (before == null || before.isDeleted) {
      return const TransactionEditFailed(EditTransactionFailure.notFound);
    }
    final String? note = _trimmedNote(changes.note);
    final Transaction candidate = Transaction(
      id: before.id,
      kind: changes.kind,
      amount: changes.amount,
      accountId: changes.accountId,
      toAccountId: changes.toAccountId,
      categoryId: changes.categoryId,
      occurredOn: changes.date,
      note: note,
      noteNorm: note == null ? null : normalizeForSearch(note), // DD-10
      origin: before.origin,
      externalRef: before.externalRef,
      createdAt: before.createdAt,
      updatedAt: utcMillis(_clock()),
    );
    checkTransactionShape(candidate); // DD-02, §5 CHECKs, DT-B, NT-01

    final String? beforeTo = before.toAccountId;
    final Set<String> referenced = <String>{
      before.accountId,
      if (beforeTo != null) beforeTo,
    };
    final Account? from = await _usableAccount(candidate.accountId, referenced);
    final String? toId = candidate.toAccountId;
    final Account? to =
        toId == null ? null : await _usableAccount(toId, referenced);
    if (from == null || (toId != null && to == null)) {
      return const TransactionEditFailed(EditTransactionFailure.accountMissing);
    }
    checkTransactionAccounts(candidate, from, to); // I-04, SD-03

    final String? categoryId = candidate.categoryId;
    if (categoryId != null) {
      final Category? category = await _categories.byId(categoryId);
      if (category == null) {
        throw TransactionRuleException(
            'DATA_MODEL §5', 'unknown category $categoryId');
      }
      if (category.kind.code != candidate.kind.code) {
        throw TransactionRuleException('DATA_MODEL §5',
            '${category.kind.code} category on a ${candidate.kind.code}');
      }
    }

    if (_sameContent(before, candidate)) {
      return TransactionEdited(before, changed: false);
    }
    if (await _transactions.update(candidate,
        expectedUpdatedAt: before.updatedAt)) {
      return TransactionEdited(candidate, changed: true);
    }
    final Transaction? now = await _transactions.byId(id);
    return TransactionEditFailed(now == null || now.isDeleted
        ? EditTransactionFailure.notFound
        : EditTransactionFailure.conflict);
  }

  /// The account [id] when it exists, is not deleted, and is active or
  /// already referenced by the row; otherwise `null`.
  Future<Account?> _usableAccount(String id, Set<String> referenced) async {
    final Account? a = await _accounts.byId(id);
    if (a == null || a.deletedAt != null) {
      return null;
    }
    return a.isActive || referenced.contains(id) ? a : null;
  }

  static String? _trimmedNote(String? raw) {
    final String? t = raw?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static bool _sameContent(Transaction a, Transaction b) =>
      a.kind == b.kind &&
      a.amount == b.amount &&
      a.accountId == b.accountId &&
      a.toAccountId == b.toAccountId &&
      a.categoryId == b.categoryId &&
      a.occurredOn == b.occurredOn &&
      a.note == b.note;
}
