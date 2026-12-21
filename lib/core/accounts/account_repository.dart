// T-082: the storage port of `accounts` (DATA_MODEL §5; ADR-0003) and its
// in-memory adapter (tests; the web demo keeps no finance data in a file,
// ADR-0009). The SQLite adapter is `sqlite_account_repository.dart`; both
// pass the same test suite.
// T-090: `byId`, `updateActive` and `archive` (MVP-F04; DD-06, DD-08).

import 'account.dart';

/// Why an account was not created or changed (SD-05; T-090).
sealed class AccountException implements Exception {
  const AccountException();
}

/// The name is empty after removing leading and trailing space (SD-05).
final class BlankAccountNameException extends AccountException {
  const BlankAccountNameException();

  @override
  String toString() => 'BlankAccountNameException (SD-05)';
}

/// An active account already has this normalised name (SD-05, QX-21).
final class DuplicateAccountNameException extends AccountException {
  const DuplicateAccountNameException(this.nameNorm);

  /// The normalised name that is taken.
  final String nameNorm;

  @override
  String toString() => 'DuplicateAccountNameException($nameNorm) (QX-21)';
}

/// There is no active account with this id: it never existed, or it is
/// archived or deleted (T-090).
final class AccountNotActiveException extends AccountException {
  const AccountNotActiveException(this.id);

  /// The id that was asked for.
  final String id;

  @override
  String toString() => 'AccountNotActiveException($id)';
}

/// Reads and writes `accounts` rows.
abstract interface class AccountRepository {
  /// Stores [account]. When [account] is active and an active account
  /// already has its `nameNorm`, throws [DuplicateAccountNameException] and
  /// stores nothing (`ux_accounts_active_name`).
  Future<void> insert(Account account);

  /// Accounts that are neither archived nor deleted, in registration order
  /// ([compareRegistrationOrder]).
  Future<List<Account>> listActive();

  /// The row with [id], archived or deleted ones included (DD-06: an
  /// archived account keeps its history); `null` when there is none.
  Future<Account?> byId(String id);

  /// Changes the name and kind of the active account [id] at [at] (UTC
  /// millis text) and returns the stored account. When nothing differs, the
  /// row is left as it is, `updated_at` included.
  ///
  /// Throws [AccountNotActiveException] when no active account has [id], and
  /// [DuplicateAccountNameException] when another active account has
  /// [nameNorm] (`ux_accounts_active_name`); nothing changes in either case.
  Future<Account> updateActive(
    String id, {
    required String name,
    required String nameNorm,
    required AccountKind kind,
    required String at,
  });

  /// Archives the active account [id] at [at]; its rows stay (DD-08). An
  /// account archived before keeps its first archive time.
  ///
  /// Throws [AccountNotActiveException] when there is no such account or it
  /// is deleted.
  Future<Account> archive(String id, String at);
}

/// An [AccountRepository] kept in memory.
final class InMemoryAccountRepository implements AccountRepository {
  final List<Account> _rows = <Account>[];

  @override
  Future<void> insert(Account account) async {
    if (_rows.any((Account a) => a.id == account.id)) {
      throw StateError('duplicate id ${account.id}');
    }
    if (account.isActive &&
        _rows.any((Account a) => a.isActive && a.nameNorm == account.nameNorm)) {
      throw DuplicateAccountNameException(account.nameNorm);
    }
    _rows.add(account);
  }

  @override
  Future<List<Account>> listActive() async {
    final List<Account> active = _rows.where((Account a) => a.isActive).toList()
      ..sort(compareRegistrationOrder);
    return List<Account>.unmodifiable(active);
  }

  @override
  Future<Account?> byId(String id) async {
    final int i = _indexOf(id);
    return i < 0 ? null : _rows[i];
  }

  @override
  Future<Account> updateActive(
    String id, {
    required String name,
    required String nameNorm,
    required AccountKind kind,
    required String at,
  }) async {
    final int i = _indexOf(id);
    if (i < 0 || !_rows[i].isActive) {
      throw AccountNotActiveException(id);
    }
    final Account current = _rows[i];
    if (current.name == name &&
        current.nameNorm == nameNorm &&
        current.kind == kind) {
      return current;
    }
    if (_rows.any((Account a) =>
        a.id != id && a.isActive && a.nameNorm == nameNorm)) {
      throw DuplicateAccountNameException(nameNorm);
    }
    return _rows[i] = current.edited(
        updatedAt: at, name: name, nameNorm: nameNorm, kind: kind);
  }

  @override
  Future<Account> archive(String id, String at) async {
    final int i = _indexOf(id);
    if (i < 0 || _rows[i].deletedAt != null) {
      throw AccountNotActiveException(id);
    }
    final Account current = _rows[i];
    if (current.archivedAt != null) {
      return current;
    }
    return _rows[i] = current.edited(updatedAt: at, archivedAt: at);
  }

  int _indexOf(String id) => _rows.indexWhere((Account a) => a.id == id);
}
