// T-087: the QuickAdd smart defaults (UI spec 6-4: `QuickAddDefaults`,
// `GetQuickAddDefaults`, SD-01…SD-04, SD-06, QT-02; DATA_MODEL §2, §6,
// DT-B, DT-C).
//
// A pure function of local data and `now`: no network, no randomness, no
// AI, so the same data always gives the same answer (SD-01, TQ-08). The
// `task` type and `origin` belong to the tasks module, which is not in v0.1
// (MVP_SCOPE): QT-02 then always gives `expense`.
//
// T-093 (ADVISOR_REPLY-019, SE-24): archived categories are never
// suggested, like archived accounts (SD-01); the SD-04 ranking skips them
// and the next active category moves up.

import '../accounts/account.dart';
import '../accounts/account_repository.dart';
import '../categories/category.dart';
import '../categories/category_repository.dart';
import '../money/money.dart';
import '../settings/settings.dart';
import '../settings/settings_keys.dart';
import '../transactions/transaction.dart';
import 'quick_add_history.dart';

/// SD-04: the ranking window, in calendar days including today.
const int categoryWindowDays = 30;

/// SD-04 / CP-01: the most categories in the picker's "frequent" section.
const int frequentCategoryLimit = 5;

/// The local calendar date (`yyyy-MM-dd`) of an instant. DT-C: today is
/// taken in the user's zone; until `app.timezone` exists that is the
/// device zone ([deviceLocalDate]).
typedef LocalDateOf = String Function(DateTime instant);

/// The device-zone date of [instant] (DT-C default).
String deviceLocalDate(DateTime instant) => isoDate(instant.toLocal());

/// `yyyy-MM-dd` of the calendar fields of [d] (its zone is not changed).
String isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// [date] (`yyyy-MM-dd`) moved by [days] calendar days.
String addDays(String date, int days) {
  final DateTime d = DateTime.utc(int.parse(date.substring(0, 4)),
      int.parse(date.substring(5, 7)), int.parse(date.substring(8, 10)));
  return isoDate(d.add(Duration(days: days)));
}

/// What the QuickAdd window shows pre-filled (UI spec 6-4).
final class QuickAddDefaults {
  const QuickAddDefaults({
    required this.type,
    required this.date,
    required this.currency,
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.frequentCategoryIds = const <String>[],
  });

  /// [TransactionKind.expense], [TransactionKind.income] or
  /// [TransactionKind.transfer].
  final TransactionKind type;

  /// Today in the user's zone, `yyyy-MM-dd`; fixed when the window opens
  /// (SD-06).
  final String date;

  /// The currency of [accountId]; the app default when it is `null`.
  final Currency currency;

  /// `null` only when no active account exists (SD-02, SD-05).
  final String? accountId;

  /// Transfer only; `null` when no other active account has the currency
  /// of [accountId] (SD-03).
  final String? toAccountId;

  /// Expense and income only; `null` = uncategorized (SD-04, QX-06).
  final String? categoryId;

  /// Expense and income only: the SD-04 ranking, at most
  /// [frequentCategoryLimit] ids, best first (CP-01). [categoryId] is its
  /// first entry.
  final List<String> frequentCategoryIds;

  @override
  bool operator ==(Object other) =>
      other is QuickAddDefaults &&
      other.type == type &&
      other.date == date &&
      other.currency == currency &&
      other.accountId == accountId &&
      other.toAccountId == toAccountId &&
      other.categoryId == categoryId &&
      _sameList(other.frequentCategoryIds, frequentCategoryIds);

  @override
  int get hashCode => Object.hash(type, date, currency, accountId,
      toAccountId, categoryId, Object.hashAll(frequentCategoryIds));

  @override
  String toString() => 'QuickAddDefaults(${type.code}, $date, '
      '${currency.code}, account: $accountId, to: $toAccountId, '
      'category: $categoryId, frequent: $frequentCategoryIds)';

  static bool _sameList(List<String> a, List<String> b) {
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

/// Computes [QuickAddDefaults] from local data (SD-01).
final class GetQuickAddDefaults {
  GetQuickAddDefaults(
    this._accounts,
    this._categories,
    this._history,
    this._settings, {
    LocalDateOf localDate = deviceLocalDate,
  }) : _localDate = localDate;

  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final QuickAddHistory _history;
  final Settings _settings;
  final LocalDateOf _localDate;

  /// The defaults for [type] (`null` ⇒ `expense`, QT-02) at [now].
  Future<QuickAddDefaults> call({
    required DateTime now,
    TransactionKind? type,
  }) async {
    final TransactionKind kind = type ?? TransactionKind.expense;
    final String today = _localDate(now);
    // SD-01: archived and deleted accounts are never suggested;
    // `listActive` is in display order (DATA_MODEL §2).
    final List<Account> active = await _accounts.listActive();

    final Account? account = await _account(kind, active);
    final Currency currency = account?.currency ??
        await _settings.read(SettingsKeys.defaultCurrency);

    if (kind == TransactionKind.transfer) {
      return QuickAddDefaults(
        type: kind,
        date: today,
        currency: currency,
        accountId: account?.id,
        toAccountId:
            account == null ? null : (await _destination(account, active))?.id,
      );
    }
    final List<String> ranked = await _rankCategories(kind, today);
    return QuickAddDefaults(
      type: kind,
      date: today,
      currency: currency,
      accountId: account?.id,
      categoryId: ranked.isEmpty ? null : ranked.first,
      frequentCategoryIds: List<String>.unmodifiable(ranked),
    );
  }

  /// SD-02: the account of the newest transaction of [kind] whose account
  /// is active; else the first active account in display order; else none.
  Future<Account?> _account(TransactionKind kind, List<Account> active) async {
    if (active.isEmpty) {
      return null;
    }
    final List<HistoryRow> newest = await _history.newestFirst(kind,
        accountIds: <String>{for (final Account a in active) a.id}, limit: 1);
    if (newest.isNotEmpty) {
      return _find(active, newest.first.accountId) ?? active.first;
    }
    return active.first;
  }

  /// SD-03: candidates are the other active accounts with the currency of
  /// [from] (no cross-currency transfer in QuickAdd, MN-06). The
  /// destination of the newest transfer from [from] if still a candidate;
  /// else the first candidate in display order; else none.
  Future<Account?> _destination(Account from, List<Account> active) async {
    final List<Account> candidates = <Account>[
      for (final Account a in active)
        if (a.id != from.id && a.currency == from.currency) a,
    ];
    if (candidates.isEmpty) {
      return null;
    }
    final List<HistoryRow> last = await _history.newestFirst(
        TransactionKind.transfer,
        accountIds: <String>{from.id},
        limit: 1);
    final String? lastTo = last.isEmpty ? null : last.first.toAccountId;
    return (lastTo == null ? null : _find(candidates, lastTo)) ??
        candidates.first;
  }

  /// SD-04: categories of [kind] transactions dated in the last
  /// [categoryWindowDays] calendar days including [today], by count, ties
  /// to the newest registration; uncategorized rows are not ranked.
  /// SE-24 (ADVISOR_REPLY-019): only active categories of [kind] are
  /// ranked, so an archived one is skipped before the limit is applied.
  Future<List<String>> _rankCategories(
      TransactionKind kind, String today) async {
    final CategoryKind categoryKind = kind == TransactionKind.income
        ? CategoryKind.income
        : CategoryKind.expense;
    final Set<String> active = <String>{
      for (final Category c in await _categories.listActive(categoryKind))
        c.id,
    };
    if (active.isEmpty) {
      return const <String>[];
    }
    final List<HistoryRow> rows = await _history.newestFirst(kind,
        fromDate: addDays(today, 1 - categoryWindowDays), toDate: today);
    final Map<String, int> counts = <String, int>{};
    final List<String> byRecency = <String>[]; // first seen = newest
    for (final HistoryRow r in rows) {
      final String? c = r.categoryId;
      if (c == null || !active.contains(c)) {
        continue;
      }
      if (!counts.containsKey(c)) {
        byRecency.add(c);
      }
      counts[c] = (counts[c] ?? 0) + 1;
    }
    final List<String> ranked = List<String>.of(byRecency);
    // Stable on equal counts: recency order from [byRecency] is kept.
    _stableSort(ranked, (String a, String b) => counts[b]! - counts[a]!);
    return ranked.length <= frequentCategoryLimit
        ? ranked
        : ranked.sublist(0, frequentCategoryLimit);
  }

  static Account? _find(List<Account> accounts, String id) {
    for (final Account a in accounts) {
      if (a.id == id) {
        return a;
      }
    }
    return null;
  }
}

/// A stable insertion sort (Dart's `List.sort` is not guaranteed stable);
/// the lists here are short (distinct categories in 30 days).
void _stableSort<T>(List<T> list, int Function(T a, T b) compare) {
  for (int i = 1; i < list.length; i++) {
    final T item = list[i];
    int j = i - 1;
    while (j >= 0 && compare(list[j], item) > 0) {
      list[j + 1] = list[j];
      j--;
    }
    list[j + 1] = item;
  }
}
