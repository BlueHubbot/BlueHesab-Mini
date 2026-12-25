// T-098: the use cases of the `budget` module (MVP_SCOPE F07; MODULE_CONTRACT
// §6: `SetBudgetLimit`, `SupersedeBudgetLimit`, `GetBudgetPeriod`; DATA_MODEL
// DD-07, DD-08, DD-09; I-01, I-06, I-08; SD-01). The UI calls these, never
// the repositories (CM-01). All amounts are `BigInt` minor units (I-01).
//
// "Current period" and every period boundary come from the caller's date
// layer (DT-D; ADR-UI-004), as in T-096: this file does no calendar math.
//
// D1 (Lead, T-098; ADVISOR_REPLY-020 follow-up): removing a limit
// ([SupersedeBudgetLimit]) inserts no row, so under DD-09 the current
// period keeps the removed limit until it ends and the next period has
// none. Making it vanish at once would be a DD-09 change (new ESC).

import 'package:bluehesab_mini/core/accounts/account_use_cases.dart' show utcMillis;
import 'package:bluehesab_mini/core/balance/home_balance.dart' show DateRange;
import 'package:bluehesab_mini/core/categories/category.dart';
import 'package:bluehesab_mini/core/categories/category_repository.dart';
import 'package:bluehesab_mini/core/ids/uuid_v7.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_query.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';

import 'budget_limit.dart';
import 'budget_limit_repository.dart';

/// Sets or changes the monthly limit of one key (DD-09): the new row
/// applies from the first day of the current period, and the previous
/// active row is stamped with the same instant, in one repository call.
final class SetBudgetLimit {
  SetBudgetLimit(
    this._limits,
    this._categories, {
    DateTime Function()? clock,
    UuidV7? ids,
  })  : _clock = clock ?? DateTime.now,
        _ids = ids ?? UuidV7(clock: clock);

  final BudgetLimitRepository _limits;
  final CategoryRepository _categories;
  final DateTime Function() _clock;
  final UuidV7 _ids;

  /// [categoryId] `null` ⇒ the overall limit. [currentPeriodStart] is the
  /// first day (DT-B) of the current period in [calendar], from the date
  /// layer. Returns the active row afterwards: the new one, or the existing
  /// one when it already has this [limit] and [calendar] (nothing changes).
  ///
  /// Throws [BudgetRuleException] when [limit] is not positive, or the
  /// category does not exist, is not an expense category, or is archived
  /// (SD-01: archived items are never offered for new data).
  Future<BudgetLimit> call({
    required Money limit,
    required BudgetCalendar calendar,
    required String currentPeriodStart,
    String? categoryId,
  }) async {
    if (limit.minor <= BigInt.zero) {
      throw const BudgetRuleException(
          'DATA_MODEL §5', 'limit_minor must be positive');
    }
    if (!isBudgetDate(currentPeriodStart)) {
      throw ArgumentError.value(currentPeriodStart, 'currentPeriodStart',
          'not a yyyy-MM-dd date');
    }
    if (categoryId != null) {
      final Category? category = await _categories.byId(categoryId);
      if (category == null) {
        throw BudgetRuleException(
            'DATA_MODEL §5', 'no category $categoryId');
      }
      if (category.kind != CategoryKind.expense) {
        throw const BudgetRuleException(
            'DD-09', 'a budget limit needs an expense category');
      }
      if (!category.isActive) {
        throw const BudgetRuleException(
            'SD-01', 'the category is archived');
      }
    }
    final BudgetLimitKey key =
        BudgetLimitKey(categoryId: categoryId, currency: limit.currency);
    final List<BudgetLimit> active = await _limits.activeFor(key);
    if (active.length == 1 &&
        active.single.limit == limit &&
        active.single.calendar == calendar) {
      return active.single;
    }
    final DateTime now = _clock();
    final String at = utcMillis(now);
    final BudgetLimit row = BudgetLimit(
      id: _ids.next(),
      categoryId: categoryId,
      limit: limit,
      calendar: calendar,
      validFrom: currentPeriodStart,
      createdAt: at,
    );
    await _limits.replaceActive(key, at: at, replacement: row);
    return row;
  }
}

/// Removes the limit of one key: stamps the active row, inserts nothing
/// (D1 above: effective from the next period, DD-09).
final class SupersedeBudgetLimit {
  SupersedeBudgetLimit(this._limits, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final BudgetLimitRepository _limits;
  final DateTime Function() _clock;

  /// Returns whether a row was stamped; `false` when [key] had no active
  /// limit (nothing changed).
  Future<bool> call(BudgetLimitKey key) async {
    final List<BudgetLimit> stamped =
        await _limits.replaceActive(key, at: utcMillis(_clock()));
    return stamped.isNotEmpty;
  }
}

/// One line of the budget page: the effective limit of a key in a period
/// and the expense it is compared with.
final class BudgetLine {
  const BudgetLine({
    required this.key,
    required this.limitId,
    required this.limit,
    required this.spent,
  });

  /// Category (or overall) and currency.
  final BudgetLimitKey key;

  /// The effective `m_budget_limits` row (DD-09).
  final String limitId;

  /// Its limit.
  final Money limit;

  /// Σ expense of the key in the period (DD-09; DD-07, DD-08).
  final Money spent;

  @override
  bool operator ==(Object other) =>
      other is BudgetLine &&
      other.key == key &&
      other.limitId == limitId &&
      other.limit == limit &&
      other.spent == spent;

  @override
  int get hashCode => Object.hash(key, limitId, limit, spent);

  @override
  String toString() => 'BudgetLine($key, $limitId, $limit, spent $spent)';
}

/// The budget of one period in one currency (MODULE_CONTRACT §6
/// `GetBudgetPeriod`).
final class BudgetPeriod {
  const BudgetPeriod({
    required this.period,
    required this.totalSpent,
    this.overall,
    this.categories = const <BudgetLine>[],
  });

  /// The period, as the date layer gave it.
  final DateRange period;

  /// Σ expense of the period in its currency, with or without a limit.
  final Money totalSpent;

  /// The overall line; `null` when no overall limit applies.
  final BudgetLine? overall;

  /// One line per category that has an effective limit, by category id
  /// (the page orders them for display).
  final List<BudgetLine> categories;
}

/// Rows read per repository call while summing.
const int budgetPeriodPageSize = 200;

/// Computes a [BudgetPeriod] (DD-09) from the limits and the transactions.
final class GetBudgetPeriod {
  const GetBudgetPeriod(this._limits, this._transactions, this._localDateOf);

  final BudgetLimitRepository _limits;
  final TransactionRepository _transactions;
  final LocalDateOf _localDateOf;

  /// [period] is one month of the budget calendar as the date layer
  /// defines it (I-08); its first day is the DD-09 `period_start`.
  Future<BudgetPeriod> call({
    required DateRange period,
    required Currency currency,
  }) async {
    final List<BudgetLimit> rows = await _limits.listForCurrency(currency);
    final Set<BudgetLimitKey> keys = <BudgetLimitKey>{
      for (final BudgetLimit r in rows) r.key,
    };
    final (BigInt total, Map<String, BigInt> byCategory) =
        await _expense(period, currency);

    BudgetLine? overall;
    final List<BudgetLine> categories = <BudgetLine>[];
    for (final BudgetLimitKey key in keys) {
      final BudgetLimit? effective = effectiveBudgetLimit(rows,
          key: key, periodStart: period.from, localDateOf: _localDateOf);
      if (effective == null) {
        continue;
      }
      final String? categoryId = key.categoryId;
      final BigInt spent = categoryId == null
          ? total
          : byCategory[categoryId] ?? BigInt.zero;
      final BudgetLine line = BudgetLine(
        key: key,
        limitId: effective.id,
        limit: effective.limit,
        spent: Money(spent, currency),
      );
      if (categoryId == null) {
        overall = line;
      } else {
        categories.add(line);
      }
    }
    categories.sort((BudgetLine a, BudgetLine b) =>
        a.key.categoryId!.compareTo(b.key.categoryId!));
    return BudgetPeriod(
      period: period,
      totalSpent: Money(total, currency),
      overall: overall,
      categories: List<BudgetLine>.unmodifiable(categories),
    );
  }

  /// Σ amount of the non-deleted expense rows of [range] in [currency], in
  /// total and per category (DD-07: transfers are never expense; DD-08,
  /// I-06: deleted rows never count).
  Future<(BigInt, Map<String, BigInt>)> _expense(
      DateRange range, Currency currency) async {
    final TransactionFilter filter =
        TransactionFilter(range: range, kind: TransactionKind.expense);
    BigInt total = BigInt.zero;
    final Map<String, BigInt> byCategory = <String, BigInt>{};
    TransactionCursor? after;
    while (true) {
      final List<Transaction> page = await _transactions.listNewestFirst(
          filter,
          limit: budgetPeriodPageSize,
          after: after);
      for (final Transaction t in page) {
        if (t.kind != TransactionKind.expense ||
            t.isDeleted ||
            t.currency != currency) {
          continue;
        }
        total += t.amount.minor;
        final String? c = t.categoryId;
        if (c != null) {
          byCategory[c] = (byCategory[c] ?? BigInt.zero) + t.amount.minor;
        }
      }
      if (page.length < budgetPeriodPageSize) {
        return (total, byCategory);
      }
      after = TransactionCursor.after(page.last);
    }
  }
}
