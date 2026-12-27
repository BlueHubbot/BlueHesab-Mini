// T-101: the SQLite adapter of [BudgetLimitRepository] over `m_budget_limits`
// (DATA_MODEL §5, DD-09; MG-05; ADR-0003: one writer connection).
//
// The table is created by `budget` module step 1 (`budget_schema.dart`), so
// the [AppDatabase] must be opened with `budgetModuleMigrations` in its
// module list. [replaceActive] checks everything first, then stamps and
// inserts inside one transaction: a failure (a broken rule, or the database
// refusing the row, e.g. an unknown category) changes nothing. The core
// never imports this file (MDC-T7).

import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:drift/drift.dart';

import 'budget_limit.dart';
import 'budget_limit_repository.dart';

/// A [BudgetLimitRepository] over the `m_budget_limits` table of
/// [AppDatabase].
final class SqliteBudgetLimitRepository implements BudgetLimitRepository {
  SqliteBudgetLimitRepository(this._db);

  final AppDatabase _db;

  static const String _columns = 'id, scope, category_id, currency, '
      'limit_minor, calendar, valid_from, superseded_at, created_at';

  static BudgetLimit _row(QueryRow r) {
    final Currency? currency = Currency.fromCode(r.read<String>('currency'));
    final BudgetCalendar? calendar =
        BudgetCalendar.fromCode(r.read<String>('calendar'));
    if (currency == null || calendar == null) {
      throw StateError('unknown currency or calendar in m_budget_limits row');
    }
    return BudgetLimit(
      id: r.read<String>('id'),
      categoryId: r.readNullable<String>('category_id'),
      limit: Money(BigInt.parse(r.read<String>('limit_minor')), currency),
      calendar: calendar,
      validFrom: r.read<String>('valid_from'),
      supersededAt: r.readNullable<String>('superseded_at'),
      createdAt: r.read<String>('created_at'),
    );
  }

  @override
  Future<List<BudgetLimit>> listForCurrency(Currency currency) async {
    final List<QueryRow> rows = await _db.customSelect(
      'SELECT $_columns FROM m_budget_limits WHERE currency = ?',
      variables: <Variable<Object>>[Variable<String>(currency.code)],
    ).get();
    return List<BudgetLimit>.unmodifiable(rows.map(_row));
  }

  @override
  Future<List<BudgetLimit>> activeFor(BudgetLimitKey key) async {
    final String? category = key.categoryId;
    final List<QueryRow> rows = await _db.customSelect(
      'SELECT $_columns FROM m_budget_limits '
      'WHERE currency = ? AND superseded_at IS NULL AND '
      '${category == null ? 'category_id IS NULL' : 'category_id = ?'}',
      variables: <Variable<Object>>[
        Variable<String>(key.currency.code),
        if (category != null) Variable<String>(category),
      ],
    ).get();
    return List<BudgetLimit>.unmodifiable(rows.map(_row));
  }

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
    }
    return _db.transaction(() async {
      if (replacement != null) {
        final QueryRow? taken = await _db.customSelect(
          'SELECT id FROM m_budget_limits WHERE id = ?',
          variables: <Variable<Object>>[Variable<String>(replacement.id)],
        ).getSingleOrNull();
        if (taken != null) {
          throw BudgetRuleException(
              'DATA_MODEL §5', 'duplicate id ${replacement.id}');
        }
      }
      final List<BudgetLimit> stamped = <BudgetLimit>[
        for (final BudgetLimit r in await activeFor(key)) r.supersede(at),
      ];
      for (final BudgetLimit s in stamped) {
        await _db.customStatement(
          'UPDATE m_budget_limits SET superseded_at = ? WHERE id = ?',
          <Object?>[at, s.id],
        );
      }
      if (replacement != null) {
        await _db.customStatement(
          'INSERT INTO m_budget_limits ($_columns) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          <Object?>[
            replacement.id,
            replacement.scope.code,
            replacement.categoryId,
            replacement.limit.currency.code,
            replacement.limit.minor.toString(),
            replacement.calendar.code,
            replacement.validFrom,
            replacement.supersededAt,
            replacement.createdAt,
          ],
        );
      }
      return List<BudgetLimit>.unmodifiable(stamped);
    });
  }
}
