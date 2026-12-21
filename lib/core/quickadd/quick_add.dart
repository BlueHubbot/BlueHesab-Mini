// T-086: the QuickAdd save and undo use-cases (UI spec 6 · use-case
// contract; IDP-01…IDP-06, UN-01; DATA_MODEL §8; I-04, I-05, I-06).
//
// The QuickAdd window reaches storage only through these (CM-01). Amounts
// are `Money` (BigInt minor units), never `int` or `double` (AGENTS.md; the
// spec's illustrative `int amountMinor` is not exact on web). Task drafts
// are not here: the tasks module is not in v0.1 (MVP_SCOPE).

import '../accounts/account.dart';
import '../accounts/account_repository.dart';
import '../accounts/account_use_cases.dart' show utcMillis;
import '../ids/uuid_v7.dart';
import '../money/money.dart';
import '../text/search_normalize.dart';
import '../transactions/transaction.dart';
import 'quick_add_store.dart';

/// IDP-02: the use-case answers within this time or reports `unknown`. A
/// behavioural constant, not a design token.
const Duration saveTimeout = Duration(seconds: 10);

/// What the QuickAdd window asks to save (UI spec 6).
sealed class QuickAddDraft {
  const QuickAddDraft();
}

/// An expense or an income (QT-01).
final class MoneyEntryDraft extends QuickAddDraft {
  const MoneyEntryDraft({
    required this.kind,
    required this.amount,
    required this.accountId,
    required this.date,
    this.categoryId,
    this.note,
  });

  /// [TransactionKind.expense] or [TransactionKind.income] only.
  final TransactionKind kind;

  /// > 0, in the currency of [accountId] (MN-01, AM-01, AM-04, DD-04).
  final Money amount;

  /// An active account (SD-05).
  final String accountId;

  /// `yyyy-MM-dd` (SD-06, DT-B).
  final String date;

  /// `null` = uncategorized (QX-06).
  final String? categoryId;

  /// Raw text; trimmed when saved, empty ⇒ none, at most 200 characters
  /// (NT-01).
  final String? note;
}

/// A transfer between two active accounts of one currency (SD-03).
final class TransferDraft extends QuickAddDraft {
  const TransferDraft({
    required this.amount,
    required this.fromAccountId,
    required this.toAccountId,
    required this.date,
    this.note,
  });

  /// > 0, in the currency of BOTH accounts.
  final Money amount;
  final String fromAccountId;

  /// Different from [fromAccountId].
  final String toAccountId;
  final String date;
  final String? note;
}

/// Why a save failed (QX-16).
enum QuickAddFailure { storageFull, accountMissing, idempotencyConflict, unknown }

/// The answer of [SaveQuickAdd].
sealed class QuickAddResult {
  const QuickAddResult();
}

/// The record is persisted (IDP-03).
final class QuickAddSaved extends QuickAddResult {
  const QuickAddSaved(this.recordId, {required this.wasDuplicate});

  /// The persisted record (a transaction id).
  final String recordId;

  /// True when this `clientRequestId` had already produced the record.
  final bool wasDuplicate;

  @override
  bool operator ==(Object other) =>
      other is QuickAddSaved &&
      other.recordId == recordId &&
      other.wasDuplicate == wasDuplicate;

  @override
  int get hashCode => Object.hash(recordId, wasDuplicate);

  @override
  String toString() => 'QuickAddSaved($recordId, duplicate: $wasDuplicate)';
}

/// Nothing was stored (IDP-04).
final class QuickAddFailed extends QuickAddResult {
  const QuickAddFailed(this.reason);

  final QuickAddFailure reason;

  @override
  bool operator ==(Object other) =>
      other is QuickAddFailed && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'QuickAddFailed(${reason.name})';
}

/// The draft breaks a rule the UI should have enforced (IDP-06).
final class _InvalidDraft implements Exception {
  const _InvalidDraft();
}

/// Saves a QuickAdd draft at most once per `clientRequestId` (IDP-01,
/// DATA_MODEL §8).
final class SaveQuickAdd {
  SaveQuickAdd(
    this._store,
    this._accounts, {
    DateTime Function()? clock,
    UuidV7? ids,
    Duration timeout = saveTimeout,
  })  : _clock = clock ?? DateTime.now,
        _ids = ids ?? UuidV7(clock: clock),
        _timeout = timeout;

  final QuickAddStore _store;
  final AccountRepository _accounts;
  final DateTime Function() _clock;
  final UuidV7 _ids;
  final Duration _timeout;

  /// Same [clientRequestId] ⇒ at most one record. Returns only after the
  /// record is persisted, or a [QuickAddFailed] with nothing stored.
  Future<QuickAddResult> call(QuickAddDraft draft,
          {required String clientRequestId}) =>
      _guarded(draft, clientRequestId).timeout(_timeout,
          onTimeout: () => const QuickAddFailed(QuickAddFailure.unknown));

  Future<QuickAddResult> _guarded(QuickAddDraft draft, String requestId) async {
    try {
      return await _save(draft, requestId);
    } on StorageFullException {
      return const QuickAddFailed(QuickAddFailure.storageFull);
    } on Object {
      // IDP-06 and any other error: a programming or storage defect; the
      // store wrote nothing (one transaction).
      return const QuickAddFailed(QuickAddFailure.unknown);
    }
  }

  Future<QuickAddResult> _save(QuickAddDraft draft, String requestId) async {
    if (requestId.isEmpty) {
      throw const _InvalidDraft();
    }
    final String now = utcMillis(_clock());
    final Transaction candidate = _candidate(draft, _ids.next(), now);
    checkTransactionShape(candidate); // DD-02, §5 CHECKs, DT-B, NT-01

    // Replay first: a retry returns the saved record even if its account
    // was archived since (IDP-01).
    final Transaction? earlier = await _store.recordFor(requestId);
    if (earlier != null) {
      return _replay(earlier, candidate);
    }

    final List<Account> active = await _accounts.listActive();
    final Account? from = _find(active, candidate.accountId);
    final String? toId = candidate.toAccountId;
    final Account? to = toId == null ? null : _find(active, toId);
    if (from == null || (toId != null && to == null)) {
      return const QuickAddFailed(QuickAddFailure.accountMissing);
    }
    checkTransactionAccounts(candidate, from, to); // I-04, SD-03

    final Transaction? raced =
        await _store.insertOnce(requestId, candidate, now);
    if (raced != null) {
      return _replay(raced, candidate);
    }
    return QuickAddSaved(candidate.id, wasDuplicate: false);
  }

  static Account? _find(List<Account> accounts, String id) {
    for (final Account a in accounts) {
      if (a.id == id) {
        return a;
      }
    }
    return null;
  }

  /// IDP-01: the same content ⇒ the saved record; other content ⇒
  /// `idempotencyConflict`, nothing stored. A soft-deleted record is still
  /// the answer (§8: no new record after undo).
  static QuickAddResult _replay(Transaction saved, Transaction candidate) {
    final bool same = saved.kind == candidate.kind &&
        saved.amount == candidate.amount &&
        saved.accountId == candidate.accountId &&
        saved.toAccountId == candidate.toAccountId &&
        saved.categoryId == candidate.categoryId &&
        saved.occurredOn == candidate.occurredOn &&
        saved.note == candidate.note;
    return same
        ? QuickAddSaved(saved.id, wasDuplicate: true)
        : const QuickAddFailed(QuickAddFailure.idempotencyConflict);
  }

  static String? _trimmedNote(String? raw) {
    final String? t = raw?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static Transaction _candidate(QuickAddDraft draft, String id, String now) =>
      switch (draft) {
        MoneyEntryDraft() => _row(
            id: id,
            now: now,
            kind: draft.kind == TransactionKind.transfer
                ? throw const _InvalidDraft()
                : draft.kind,
            amount: draft.amount,
            accountId: draft.accountId,
            categoryId: draft.categoryId,
            date: draft.date,
            rawNote: draft.note,
          ),
        TransferDraft() => _row(
            id: id,
            now: now,
            kind: TransactionKind.transfer,
            amount: draft.amount,
            accountId: draft.fromAccountId,
            toAccountId: draft.toAccountId,
            date: draft.date,
            rawNote: draft.note,
          ),
      };

  static Transaction _row({
    required String id,
    required String now,
    required TransactionKind kind,
    required Money amount,
    required String accountId,
    required String date,
    String? toAccountId,
    String? categoryId,
    String? rawNote,
  }) {
    final String? note = _trimmedNote(rawNote);
    return Transaction(
      id: id,
      kind: kind,
      amount: amount,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      occurredOn: date,
      note: note,
      noteNorm: note == null ? null : normalizeForSearch(note), // DD-10
      createdAt: now,
      updatedAt: now,
    );
  }
}

/// Undoes a QuickAdd save by soft-deleting the record (UN-01, I-06).
final class UndoQuickAdd {
  UndoQuickAdd(this._store, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final QuickAddStore _store;
  final DateTime Function() _clock;

  /// Idempotent. After `true` the record is gone from lists, totals and
  /// reports; `false` when there is no such record or the store failed, and
  /// then nothing changed (the caller shows QX-17).
  Future<bool> call(String recordId) async {
    try {
      final Transaction? t = await _store.byId(recordId);
      if (t == null) {
        return false;
      }
      if (!t.isDeleted) {
        await _store.softDelete(recordId, utcMillis(_clock()));
      }
      return true;
    } on Object {
      return false;
    }
  }
}
