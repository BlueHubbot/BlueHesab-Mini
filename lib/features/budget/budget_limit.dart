// T-098: one `m_budget_limits` row of the `budget` module and the DD-09
// effective-limit rule (MVP_SCOPE F07; MODULE_CONTRACT §5, §6; DATA_MODEL
// §5, DT-A, DT-B, DD-09; ESC-020 → ADVISOR_REPLY-020).
//
// Rows are versioned, never overwritten: a change inserts a new row and
// stamps `superseded_at` on the previous one. Which row a period uses is
// [effectiveBudgetLimit]. Calendar math is not done here: the period start
// comes from the caller and the conversion of a DT-A instant to a local
// date is a [LocalDateOf] from the date layer (DT-D; ADR-UI-004), as in
// T-096. The core never imports this file (MDC-T7).

import 'package:bluehesab_mini/core/money/money.dart';

/// `m_budget_limits.scope`.
enum BudgetScope {
  overall('overall'),
  category('category');

  const BudgetScope(this.code);

  /// The stored value.
  final String code;

  /// The scope stored as [code], or `null` when there is none.
  static BudgetScope? fromCode(String code) {
    for (final BudgetScope s in BudgetScope.values) {
      if (s.code == code) {
        return s;
      }
    }
    return null;
  }
}

/// `m_budget_limits.calendar`: the month boundaries of the row, fixed at
/// creation (DD-09).
enum BudgetCalendar {
  jalali('jalali'),
  gregorian('gregorian');

  const BudgetCalendar(this.code);

  /// The stored value.
  final String code;

  /// The calendar stored as [code], or `null` when there is none.
  static BudgetCalendar? fromCode(String code) {
    for (final BudgetCalendar c in BudgetCalendar.values) {
      if (c.code == code) {
        return c;
      }
    }
    return null;
  }
}

/// The local `yyyy-MM-dd` date (DT-B) of a DT-A instant, as the date layer
/// computes it in the user's time zone (DD-09: "converted to a local date
/// by the date layer").
typedef LocalDateOf = String Function(String instantUtc);

/// A broken DD-09 / DATA_MODEL §5 rule; nothing was stored.
final class BudgetRuleException implements Exception {
  const BudgetRuleException(this.ruleId, this.message);

  /// The rule, e.g. `DD-09`.
  final String ruleId;

  /// What was wrong.
  final String message;

  @override
  String toString() => 'BudgetRuleException($ruleId): $message';
}

/// The limits that replace each other: one category (or the overall limit,
/// [categoryId] `null`) in one currency (DD-09).
final class BudgetLimitKey {
  const BudgetLimitKey({required this.currency, this.categoryId});

  /// `null` ⇒ the overall limit.
  final String? categoryId;

  /// The currency of the limit and of the expenses it is compared with.
  final Currency currency;

  /// `overall` when [categoryId] is `null`, else `category`.
  BudgetScope get scope =>
      categoryId == null ? BudgetScope.overall : BudgetScope.category;

  @override
  bool operator ==(Object other) =>
      other is BudgetLimitKey &&
      other.categoryId == categoryId &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(categoryId, currency);

  @override
  String toString() => 'BudgetLimitKey(${categoryId ?? 'overall'}, '
      '${currency.code})';
}

/// One `m_budget_limits` row (DATA_MODEL §5).
final class BudgetLimit {
  const BudgetLimit({
    required this.id,
    required this.limit,
    required this.calendar,
    required this.validFrom,
    required this.createdAt,
    this.categoryId,
    this.supersededAt,
  });

  /// UUIDv7 text (DATA_MODEL §2).
  final String id;

  /// `null` ⇒ scope `overall`.
  final String? categoryId;

  /// `limit_minor` and `currency`; always positive.
  final Money limit;

  /// Month boundaries of this row.
  final BudgetCalendar calendar;

  /// DT-B date: the first day of the first period this row applies to.
  final String validFrom;

  /// DT-A instant of the change that replaced or removed this row;
  /// `null` ⇒ active.
  final String? supersededAt;

  /// DT-A instant.
  final String createdAt;

  /// The stored scope.
  BudgetScope get scope =>
      categoryId == null ? BudgetScope.overall : BudgetScope.category;

  /// The key of the limits this row replaces or is replaced by.
  BudgetLimitKey get key =>
      BudgetLimitKey(categoryId: categoryId, currency: limit.currency);

  /// Not superseded yet.
  bool get isActive => supersededAt == null;

  /// This row with `superseded_at` = [at].
  BudgetLimit supersede(String at) => BudgetLimit(
        id: id,
        categoryId: categoryId,
        limit: limit,
        calendar: calendar,
        validFrom: validFrom,
        supersededAt: at,
        createdAt: createdAt,
      );

  @override
  bool operator ==(Object other) =>
      other is BudgetLimit &&
      other.id == id &&
      other.categoryId == categoryId &&
      other.limit == limit &&
      other.calendar == calendar &&
      other.validFrom == validFrom &&
      other.supersededAt == supersededAt &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, categoryId, limit, calendar, validFrom,
      supersededAt, createdAt);

  @override
  String toString() => 'BudgetLimit($id, ${categoryId ?? 'overall'}, $limit, '
      'from $validFrom, superseded $supersededAt)';
}

final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Whether [s] is a real `yyyy-MM-dd` Gregorian date (DT-B).
bool isBudgetDate(String s) {
  if (!_isoDate.hasMatch(s)) {
    return false;
  }
  final int y = int.parse(s.substring(0, 4));
  final int m = int.parse(s.substring(5, 7));
  final int d = int.parse(s.substring(8, 10));
  if (m < 1 || m > 12 || d < 1) {
    return false;
  }
  final DateTime t = DateTime.utc(y, m, d);
  return t.year == y && t.month == m && t.day == d;
}

/// Mirrors the table CHECKs of `m_budget_limits`, so a bad row fails here
/// with a typed error before any store sees it.
void checkBudgetLimitShape(BudgetLimit row) {
  if (row.id.isEmpty) {
    throw const BudgetRuleException('DATA_MODEL §2', 'id is empty');
  }
  if (row.limit.minor <= BigInt.zero) {
    throw const BudgetRuleException(
        'DATA_MODEL §5', 'limit_minor must be positive');
  }
  final String? category = row.categoryId;
  if (category != null && category.isEmpty) {
    throw const BudgetRuleException(
        'DATA_MODEL §5', 'category_id is empty');
  }
  if (!isBudgetDate(row.validFrom)) {
    throw const BudgetRuleException(
        'DT-B', 'valid_from is not a yyyy-MM-dd date');
  }
}

/// DD-09 tie order: later `valid_from`, then later `created_at`, then the
/// greatest `id`. Positive when [a] wins over [b].
int compareBudgetLimitPrecedence(BudgetLimit a, BudgetLimit b) {
  final int byValidFrom = a.validFrom.compareTo(b.validFrom);
  if (byValidFrom != 0) {
    return byValidFrom;
  }
  final int byCreated = a.createdAt.compareTo(b.createdAt);
  if (byCreated != 0) {
    return byCreated;
  }
  return a.id.compareTo(b.id);
}

/// DD-09 (ESC-020, ADVISOR_REPLY-020): the row of [key] that applies to the
/// period starting on [periodStart] (DT-B), or `null` when none does.
///
/// Candidates are the rows of [key] with `valid_from ≤ periodStart` whose
/// `superseded_at` is null or, converted by [localDateOf], on or after
/// [periodStart]; the winner is the last one in
/// [compareBudgetLimitPrecedence] order. Rows of other keys are ignored.
BudgetLimit? effectiveBudgetLimit(
  Iterable<BudgetLimit> rows, {
  required BudgetLimitKey key,
  required String periodStart,
  required LocalDateOf localDateOf,
}) {
  if (!isBudgetDate(periodStart)) {
    throw ArgumentError.value(
        periodStart, 'periodStart', 'not a yyyy-MM-dd date');
  }
  BudgetLimit? best;
  for (final BudgetLimit row in rows) {
    if (row.key != key) {
      continue;
    }
    if (row.validFrom.compareTo(periodStart) > 0) {
      continue;
    }
    final String? superseded = row.supersededAt;
    if (superseded != null &&
        localDateOf(superseded).compareTo(periodStart) < 0) {
      continue;
    }
    if (best == null || compareBudgetLimitPrecedence(row, best) > 0) {
      best = row;
    }
  }
  return best;
}
