// T-082: account use-cases (CM-01: the UI reaches accounts only through
// these). `CreateAccount` follows SD-05: the name is compared after removing
// leading and trailing space and after `normalizeForSearch` (3-8); only
// active accounts count; nothing is created without an explicit call (no
// default account, DATA_MODEL §7).

import '../ids/uuid_v7.dart';
import '../money/money.dart';
import '../text/search_normalize.dart';
import 'account.dart';
import 'account_repository.dart';

/// UTC ISO-8601 with exactly milliseconds (DT-A), e.g.
/// `2026-12-17T05:30:00.123Z`.
String utcMillis(DateTime t) => DateTime.fromMillisecondsSinceEpoch(
        t.toUtc().millisecondsSinceEpoch,
        isUtc: true)
    .toIso8601String();

/// Creates an account (SD-05; PK-07 calls it from QuickAdd).
final class CreateAccount {
  CreateAccount(this._repository, {DateTime Function()? clock, UuidV7? ids})
      : _clock = clock ?? DateTime.now,
        _ids = ids ?? UuidV7(clock: clock);

  final AccountRepository _repository;
  final DateTime Function() _clock;
  final UuidV7 _ids;

  /// Stores a new active account named [name] (trimmed) of [kind]. The
  /// account currency is the currency of [opening]; SD-05 passes zero in
  /// the app default currency.
  ///
  /// Throws [BlankAccountNameException] or [DuplicateAccountNameException]
  /// and stores nothing in that case.
  Future<Account> call({
    required String name,
    required AccountKind kind,
    required Money opening,
  }) async {
    final String trimmed = name.trim();
    final String norm = normalizeForSearch(trimmed);
    if (norm.isEmpty) {
      throw const BlankAccountNameException();
    }
    final String now = utcMillis(_clock());
    final Account account = Account(
      id: _ids.next(),
      name: trimmed,
      nameNorm: norm,
      kind: kind,
      opening: opening,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.insert(account);
    return account;
  }
}

/// The active accounts in registration order (Home HM-03/HMX-04, pickers).
final class ListActiveAccounts {
  ListActiveAccounts(this._repository);

  final AccountRepository _repository;

  Future<List<Account>> call() => _repository.listActive();
}
