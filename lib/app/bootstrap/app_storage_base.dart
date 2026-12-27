// T-075: what the composition root gets from app storage (ADR-0003,
// ADR-0009 §1). Platform-neutral: no `dart:io`, `dart:ffi` or drift native
// import here, so the web demo compiles it.
// T-083: the accounts port on the same storage (CM-01: the app reaches it
// only through use-cases; ADR-0003: the SQLite adapter shares the one writer
// connection with the settings store).
// T-089: the transactions port on the same storage, for `GetHomeBalance`.
// T-102: the `budget` module's limits port (MG-05): the SQLite adapter when
// the module list has `budget`, null when it does not (MDC-T7).

import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:bluehesab_mini/features/budget/budget_limit_repository.dart';

/// The settings store the app runs on, and how it was obtained.
final class AppStorage {
  /// A store backed by the app database file; [close] closes the one
  /// writer connection (ADR-0003).
  AppStorage.persistent(this.settings, Future<void> Function() close,
      {required this.accounts,
      required this.transactions,
      required this.budgetLimits})
      : persistent = true,
        openError = null,
        _close = close;

  /// A store that lives in memory only: the web demo (ADR-0009 §1), or a
  /// native start whose database could not be opened ([openError] set; the
  /// file is left untouched, MG-03).
  AppStorage.memory({this.openError})
      : settings = InMemorySettingsStore(),
        accounts = InMemoryAccountRepository(),
        transactions = InMemoryTransactionRepository(),
        budgetLimits = InMemoryBudgetLimitRepository(),
        persistent = false,
        _close = _noop;

  /// The store `Settings` reads and writes.
  final SettingsStore settings;

  /// The `accounts` table (DATA_MODEL §5), or memory (web, open error).
  final AccountRepository accounts;

  /// The `transactions` table (DATA_MODEL §5), or memory (web, open error).
  final TransactionRepository transactions;

  /// The `budget` module's `m_budget_limits` (DATA_MODEL §5), or memory
  /// (web, open error); null when this build's module list has no `budget`
  /// (MDC-T7).
  final BudgetLimitRepository? budgetLimits;

  /// Whether settings survive a restart.
  final bool persistent;

  /// Why the database file was not used, or null. Kept for the error page of
  /// a later packet (MG-02/MG-03 "recoverable error"); nothing shows it yet.
  final Object? openError;

  final Future<void> Function() _close;

  /// Releases the database connection, if any.
  Future<void> close() => _close();

  static Future<void> _noop() async {}
}
