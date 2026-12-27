// T-098: the storage port of `m_budget_limits` (DATA_MODEL §5; MODULE_CONTRACT
// §5) and its in-memory adapter (tests; the web demo keeps no finance data
// in a file, ADR-0009).
//
// The SQLite adapter is `sqlite_budget_limit_repository.dart` (T-101, over
// `budget` module step 1, MG-05); it keeps
// [BudgetLimitRepository.replaceActive] atomic: one transaction for the
// stamp and the insert.

import 'package:bluehesab_mini/core/money/money.dart';

import 'budget_limit.dart';

/// Reads and writes `m_budget_limits` rows. Rows are never updated except
/// for `superseded_at`, and never deleted (DD-09: versioned, not
/// overwritten).
abstract interface class BudgetLimitRepository {
  /// Every row in [currency], superseded or not, in no particular order.
  Future<List<BudgetLimit>> listForCurrency(Currency currency);

  /// The rows of [key] that are not superseded (normally at most one).
  Future<List<BudgetLimit>> activeFor(BudgetLimitKey key);

  /// In one step: stamps `superseded_at` = [at] on every active row of
  /// [key], then stores [replacement] when it is given. Throws
  /// [BudgetRuleException] (and changes nothing) when [replacement] breaks
  /// a rule, belongs to another key, or is not active. Returns the rows
  /// that were stamped.
  Future<List<BudgetLimit>> replaceActive(
    BudgetLimitKey key, {
    required String at,
    BudgetLimit? replacement,
  });
}

/// A [BudgetLimitRepository] kept in memory.
final class InMemoryBudgetLimitRepository implements BudgetLimitRepository {
  final Map<String, BudgetLimit> _rows = <String, BudgetLimit>{};

  /// Every row, in no particular order (read-only).
  Iterable<BudgetLimit> get rows => List<BudgetLimit>.unmodifiable(_rows.values);

  /// Stores [row] as it is (test set-up of history, e.g. equal stamps).
  void seed(BudgetLimit row) {
    checkBudgetLimitShape(row);
    if (_rows.containsKey(row.id)) {
      throw BudgetRuleException('DATA_MODEL §5', 'duplicate id ${row.id}');
    }
    _rows[row.id] = row;
  }

  @override
  Future<List<BudgetLimit>> listForCurrency(Currency currency) async =>
      _rows.values
          .where((BudgetLimit r) => r.limit.currency == currency)
          .toList();

  @override
  Future<List<BudgetLimit>> activeFor(BudgetLimitKey key) async => _rows.values
      .where((BudgetLimit r) => r.key == key && r.isActive)
      .toList();

  @override
  Future<List<BudgetLimit>> replaceActive(
    BudgetLimitKey key, {
    required String at,
    BudgetLimit? replacement,
  }) async {
    if (replacement != null) {
      checkBudgetLimitShape(replacement);
      if (replacement.key != key) {
        throw const BudgetRuleException(
            'DD-09', 'the replacement belongs to another key');
      }
      if (!replacement.isActive) {
        throw const BudgetRuleException(
            'DD-09', 'the replacement is already superseded');
      }
      if (_rows.containsKey(replacement.id)) {
        throw BudgetRuleException(
            'DATA_MODEL §5', 'duplicate id ${replacement.id}');
      }
    }
    final List<BudgetLimit> stamped = <BudgetLimit>[];
    for (final BudgetLimit r in await activeFor(key)) {
      final BudgetLimit s = r.supersede(at);
      _rows[r.id] = s;
      stamped.add(s);
    }
    if (replacement != null) {
      _rows[replacement.id] = replacement;
    }
    return stamped;
  }
}
