// T-094: delete a transaction with undo (MVP_SCOPE F06 «حذف با واگرد»;
// DATA_MODEL DD-08, I-06, I-07). The UI calls these, never the repository
// (CM-01).
//
// A delete is a soft delete: the row stays until maintenance purges it
// (DD-08) and is invisible to every list, total and report meanwhile
// (I-06). The undo is a restore guarded by the stamp of that delete, so it
// never brings back a row that another action deleted (for example
// `UndoQuickAdd`). No amount is computed here: balances are recomputed from
// the rows (I-07), so a restored row counts again exactly as before.

import '../accounts/account_use_cases.dart' show utcMillis;
import 'transaction.dart';
import 'transaction_repository.dart';

/// What [RestoreTransaction] needs to undo one [DeleteTransaction] call.
final class TransactionDeletion {
  const TransactionDeletion(this.id, this.deletedAt);

  /// The deleted row.
  final String id;

  /// The stamp the delete wrote to `deleted_at` (DT-A).
  final String deletedAt;

  @override
  bool operator ==(Object other) =>
      other is TransactionDeletion &&
      other.id == id &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(id, deletedAt);

  @override
  String toString() => 'TransactionDeletion($id, $deletedAt)';
}

/// Soft-deletes a visible transaction (F06, DD-08, I-06). Any kind,
/// transfers included (DD-07: one row), on an active or archived account.
final class DeleteTransaction {
  DeleteTransaction(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final TransactionRepository _repository;
  final DateTime Function() _clock;

  /// Returns the deletion to hand to [RestoreTransaction], or `null` when
  /// there is no such row or it is already deleted; then nothing changed.
  /// Store errors are not caught: the caller reports them.
  Future<TransactionDeletion?> call(String id) async {
    final Transaction? t = await _repository.byId(id);
    if (t == null || t.isDeleted) {
      return null;
    }
    final String at = utcMillis(_clock());
    await _repository.softDelete(id, at);
    final Transaction? after = await _repository.byId(id);
    if (after == null || after.deletedAt != at) {
      return null;
    }
    return TransactionDeletion(id, at);
  }
}

/// Undoes one [DeleteTransaction] call (F06; like UN-01, no confirmation).
final class RestoreTransaction {
  RestoreTransaction(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final TransactionRepository _repository;
  final DateTime Function() _clock;

  /// Idempotent. `true` when the row is visible afterwards: restored now,
  /// or already restored by an earlier call. `false` when the row is gone
  /// (purged), was deleted again at another instant, or the store failed;
  /// then nothing changed (the caller shows the undo error, as QX-17).
  Future<bool> call(TransactionDeletion deletion) async {
    try {
      if (await _repository.restore(deletion.id,
          deletedAt: deletion.deletedAt, at: utcMillis(_clock()))) {
        return true;
      }
      final Transaction? t = await _repository.byId(deletion.id);
      return t != null && !t.isDeleted;
    } on Object {
      return false;
    }
  }
}
