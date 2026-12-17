// T-082: the storage port of `accounts` (DATA_MODEL §5; ADR-0003) and its
// in-memory adapter (tests; the web demo keeps no finance data in a file,
// ADR-0009). The SQLite adapter is `sqlite_account_repository.dart`; both
// pass the same test suite.

import 'account.dart';

/// Why an account was not created (SD-05).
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

/// Reads and writes `accounts` rows.
abstract interface class AccountRepository {
  /// Stores [account]. When [account] is active and an active account
  /// already has its `nameNorm`, throws [DuplicateAccountNameException] and
  /// stores nothing (`ux_accounts_active_name`).
  Future<void> insert(Account account);

  /// Accounts that are neither archived nor deleted, in registration order
  /// ([compareRegistrationOrder]).
  Future<List<Account>> listActive();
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
}
