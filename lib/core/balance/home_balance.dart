// T-088: the numbers of the Home balance card (HM-03, SC-05 / IN-7; MN-06;
// DATA_MODEL §1.3, §2; I-01, I-03, I-06, I-07, I-08).
//
// Totals are recomputed from the rows with `accountBalance` (I-07), one per
// currency and never summed across currencies (MN-06). The month is a date
// range given by the caller: its boundaries belong to the calendar layer
// (I-08; ADR-UI-004), so nothing here knows which calendar is in use.
// Display (unit, digits, «+N») is the formatter's and the UI's job.
//
// T-104 (DD-06 alignment): the totals stay those of the active accounts
// (SC-05), but the month rows count every non-deleted income/expense row of
// the range in the card's one currency, archived accounts included (DD-06:
// archived accounts keep their history and appear in reports). They use the
// same sum as the `monthSpending` widget ([sumInPeriod]), so the card's
// month expense row and the widget never disagree for the same range.

import '../accounts/account.dart';
import '../accounts/account_repository.dart';
import '../money/money.dart';
import '../transactions/account_balance.dart';
import '../transactions/transaction.dart';
import '../transactions/transaction_repository.dart';
import 'period_sum.dart';

/// An inclusive range of calendar dates, `yyyy-MM-dd` (DT-B).
final class DateRange {
  /// Throws [ArgumentError] when a bound is not a real date or [from] is
  /// after [to].
  DateRange(this.from, this.to) {
    if (!_isRealDate(from)) {
      throw ArgumentError.value(from, 'from', 'not a yyyy-MM-dd date');
    }
    if (!_isRealDate(to)) {
      throw ArgumentError.value(to, 'to', 'not a yyyy-MM-dd date');
    }
    if (from.compareTo(to) > 0) {
      throw ArgumentError('from ($from) is after to ($to)');
    }
  }

  /// First day, included.
  final String from;

  /// Last day, included.
  final String to;

  /// Whether [date] (`yyyy-MM-dd`) is inside the range.
  bool contains(String date) =>
      date.compareTo(from) >= 0 && date.compareTo(to) <= 0;
}

/// What the balance card shows, as domain values (HM-03, SC-05).
final class HomeBalance {
  const HomeBalance({
    this.totals = const <Money>[],
    this.monthIncome,
    this.monthExpense,
  });

  /// One total per currency of the active accounts, in the order of the
  /// first account of each currency in display order (SC-05). Empty when
  /// there is no active account (HM-03 empty state).
  final List<Money> totals;

  /// Income in the given range; only with exactly one currency (SC-05).
  final Money? monthIncome;

  /// Expense in the given range; only with exactly one currency (SC-05).
  final Money? monthExpense;

  /// Whether any active account exists.
  bool get hasAccount => totals.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is HomeBalance &&
      other.monthIncome == monthIncome &&
      other.monthExpense == monthExpense &&
      _sameList(other.totals, totals);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(totals), monthIncome, monthExpense);

  @override
  String toString() =>
      'HomeBalance($totals, income: $monthIncome, expense: $monthExpense)';

  static bool _sameList(List<Money> a, List<Money> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

/// Computes [HomeBalance] from the accounts and transactions (HM-03).
final class GetHomeBalance {
  GetHomeBalance(this._accounts, this._transactions);

  final AccountRepository _accounts;
  final TransactionRepository _transactions;

  /// The card's numbers. [month] is "this month" as the calendar layer
  /// defines it (I-08); `null` ⇒ no month figures.
  Future<HomeBalance> call({DateRange? month}) async {
    // `listActive` is in display order (DATA_MODEL §2); archived and
    // deleted accounts are not counted.
    final List<Account> active = await _accounts.listActive();
    if (active.isEmpty) {
      return const HomeBalance();
    }

    // SC-05: currency order = first account of each currency in the list.
    final Map<Currency, BigInt> totals = <Currency, BigInt>{};
    for (final Account a in active) {
      final List<Transaction> rows = await _transactions.listForAccount(a.id);
      final Money balance = accountBalance(a, rows); // I-04, I-06, I-07
      totals[a.currency] = (totals[a.currency] ?? BigInt.zero) + balance.minor;
    }

    final List<Money> byCurrency = List<Money>.unmodifiable(<Money>[
      for (final MapEntry<Currency, BigInt> e in totals.entries)
        Money(e.value, e.key),
    ]);
    if (month == null || byCurrency.length != 1) {
      // SC-05: with several currencies there are no month rows (MN-06).
      return HomeBalance(totals: byCurrency);
    }
    // T-104: every non-deleted row of the range in this currency, whatever
    // the account's status (DD-06, DD-07, DD-08); same sum as HM-04.
    final Currency only = byCurrency.single.currency;
    final BigInt income = await sumInPeriod(_transactions,
        range: month, kind: TransactionKind.income, currency: only);
    final BigInt expense = await sumInPeriod(_transactions,
        range: month, kind: TransactionKind.expense, currency: only);
    return HomeBalance(
      totals: byCurrency,
      monthIncome: Money(income, only),
      monthExpense: Money(expense, only),
    );
  }
}

final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

bool _isRealDate(String s) {
  if (!_isoDate.hasMatch(s)) {
    return false;
  }
  final int y = int.parse(s.substring(0, 4));
  final int m = int.parse(s.substring(5, 7));
  final int d = int.parse(s.substring(8, 10));
  final DateTime t = DateTime.utc(y, m, d);
  return t.year == y && t.month == m && t.day == d;
}
