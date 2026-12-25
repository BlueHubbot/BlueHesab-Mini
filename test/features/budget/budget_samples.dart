// T-098: synthetic budget rows and date converters shared by the budget
// tests. Not a test file (no `_test` suffix).

import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/features/budget/budget_limit.dart';

/// Toman → rial (the stored unit, DD-01).
BigInt toman(int t) => BigInt.from(t) * BigInt.from(10);

String _two(int n) => n.toString().padLeft(2, '0');

String _date(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${_two(t.month)}-${_two(t.day)}';

/// The local date in Asia/Tehran: a fixed +03:30, which holds for every
/// instant used here (no DST since 2023; T-007, SP-04).
String tehranDate(String instantUtc) => _date(DateTime.parse(instantUtc)
    .toUtc()
    .add(const Duration(hours: 3, minutes: 30)));

/// The UTC date of an instant: the wrong conversion, used to show that the
/// local date decides (ADVISOR_REPLY-020 vector d).
String utcDate(String instantUtc) => _date(DateTime.parse(instantUtc).toUtc());

/// One `m_budget_limits` row.
BudgetLimit limitRow(
  String id, {
  required int tomans,
  required String validFrom,
  required String createdAt,
  String? categoryId,
  String? supersededAt,
  Currency currency = Currency.irr,
  BudgetCalendar calendar = BudgetCalendar.gregorian,
}) =>
    BudgetLimit(
      id: id,
      categoryId: categoryId,
      limit: Money(
          currency == Currency.irr ? toman(tomans) : BigInt.from(tomans),
          currency),
      calendar: calendar,
      validFrom: validFrom,
      supersededAt: supersededAt,
      createdAt: createdAt,
    );
