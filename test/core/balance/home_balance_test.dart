// T-088: GetHomeBalance on the in-memory and the SQLite repositories (HM-03,
// SC-05 / IN-7, MN-06; DATA_MODEL §1.3, §2; I-01, I-03, I-06, I-07, I-08).
// T-104: month rows include archived accounts' rows (DD-06) and match
// GetMonthSpending.
// Synthetic data only.

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/balance/month_spending.dart';
import 'package:bluehesab_mini/core/balance/period_sum.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

/// Registration instant number [n] (later n ⇒ newer).
String at(int n) =>
    DateTime.utc(2026, 11, 1).add(Duration(minutes: n)).toIso8601String();

Money irr(int rial) => Money.rial(BigInt.from(rial));
Money usd(int cents) => Money(BigInt.from(cents), Currency.usd);

Account account(String id, int order,
        {Money? opening, int created = 0, bool archived = false}) =>
    Account(
      id: id,
      name: id,
      nameNorm: id,
      kind: AccountKind.bank,
      opening: opening ?? irr(0),
      sortOrder: order,
      createdAt: at(created),
      updatedAt: at(created),
      archivedAt: archived ? at(created) : null,
    );

int _n = 0;

Transaction tx(
  TransactionKind kind,
  String accountId,
  Money amount, {
  String? toAccountId,
  String occurredOn = '2026-12-10',
  bool deleted = false,
}) {
  final String created = at(100 + _n);
  return Transaction(
    id: 'tx-${(_n++).toString().padLeft(4, '0')}',
    kind: kind,
    amount: amount,
    accountId: accountId,
    toAccountId: toAccountId,
    occurredOn: occurredOn,
    createdAt: created,
    updatedAt: created,
    deletedAt: deleted ? created : null,
  );
}

const TransactionKind expense = TransactionKind.expense;
const TransactionKind income = TransactionKind.income;
const TransactionKind transfer = TransactionKind.transfer;

/// "This month" as a calendar layer would give it (I-08); here 1–31 Dec.
final DateRange december = DateRange('2026-12-01', '2026-12-31');

/// One store under test.
final class Env {
  Env(this.accounts, this.transactions, this.close);

  final AccountRepository accounts;
  final TransactionRepository transactions;
  final Future<void> Function() close;

  Future<void> seed(List<Account> as,
      [List<Transaction> ts = const <Transaction>[]]) async {
    for (final Account a in as) {
      await accounts.insert(a);
    }
    for (final Transaction t in ts) {
      await transactions.insert(t);
    }
  }

  Future<HomeBalance> get({DateRange? month}) =>
      GetHomeBalance(accounts, transactions)(month: month);
}

Future<Env> memoryEnv() async => Env(
    InMemoryAccountRepository(), InMemoryTransactionRepository(), () async {});

Future<Env> sqliteEnv() async {
  final AppDatabase db = openInMemoryAppDatabase();
  return Env(SqliteAccountRepository(db), SqliteTransactionRepository(db),
      db.close);
}

void contract(String name, Future<Env> Function() open) {
  group('GetHomeBalance: $name', () {
    late Env e;
    setUp(() async => e = await open());
    tearDown(() => e.close());

    test('HM-03: no active account ⇒ no totals, no month figures', () async {
      expect(await e.get(month: december), const HomeBalance());
      expect((await e.get()).hasAccount, isFalse);
    });

    test('HM-03: only archived accounts ⇒ the empty state too', () async {
      await e.seed(
          <Account>[account('old', 1, opening: irr(500), archived: true)]);
      expect(await e.get(month: december), const HomeBalance());
    });

    test('I-07: one currency, total = openings + effects; month rows',
        () async {
      await e.seed(<Account>[
        account('cash', 1, opening: irr(10000)),
        account('bank', 2, opening: irr(-2500)),
      ], <Transaction>[
        tx(income, 'cash', irr(7000)),
        tx(expense, 'cash', irr(3000)),
        tx(expense, 'bank', irr(100)),
        tx(transfer, 'cash', irr(4000), toAccountId: 'bank'),
        // Outside the month: in the total, not in the month rows.
        tx(income, 'bank', irr(900), occurredOn: '2026-11-30'),
        tx(expense, 'cash', irr(50), occurredOn: '2027-01-01'),
      ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.totals,
          <Money>[irr(10000 - 2500 + 7000 + 900 - 3000 - 100 - 50)]);
      expect(b.monthIncome, irr(7000));
      expect(b.monthExpense, irr(3000 + 100));
      expect(b.hasAccount, isTrue);
      // Same data ⇒ same answer.
      expect(await e.get(month: december), b);
    });

    test('I-08: the range bounds are both included', () async {
      await e.seed(<Account>[account('cash', 1)], <Transaction>[
        tx(income, 'cash', irr(1), occurredOn: '2026-12-01'),
        tx(income, 'cash', irr(10), occurredOn: '2026-12-31'),
        tx(expense, 'cash', irr(100), occurredOn: '2026-11-30'),
        tx(expense, 'cash', irr(1000), occurredOn: '2026-12-31'),
      ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.monthIncome, irr(11));
      expect(b.monthExpense, irr(1000));
    });

    test('I-03: a transfer between active accounts is not income or expense '
        'and leaves the total unchanged', () async {
      await e.seed(<Account>[
        account('cash', 1, opening: irr(5000)),
        account('bank', 2, opening: irr(5000)),
      ]);
      final HomeBalance before = await e.get(month: december);
      await e.transactions
          .insert(tx(transfer, 'cash', irr(3000), toAccountId: 'bank'));
      await e.transactions
          .insert(tx(transfer, 'bank', irr(700), toAccountId: 'cash'));
      final HomeBalance after = await e.get(month: december);
      expect(after.totals, before.totals);
      expect(after.totals, <Money>[irr(10000)]);
      expect(after.monthIncome, irr(0));
      expect(after.monthExpense, irr(0));
    });

    test('I-06: deleted rows are not counted anywhere', () async {
      await e.seed(<Account>[account('cash', 1, opening: irr(100))],
          <Transaction>[
            tx(income, 'cash', irr(5000), deleted: true),
            tx(expense, 'cash', irr(40)),
          ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.totals, <Money>[irr(60)]);
      expect(b.monthIncome, irr(0));
      expect(b.monthExpense, irr(40));
      final Transaction gone = tx(expense, 'cash', irr(30));
      await e.transactions.insert(gone);
      await e.transactions.softDelete(gone.id, at(999));
      expect(await e.get(month: december), b);
    });

    test('archived accounts are not in the totals; T-104 (DD-06): their '
        'rows of the month are in the month rows', () async {
      await e.seed(<Account>[
        account('cash', 1, opening: irr(100)),
        account('old', 2, opening: irr(1000000), archived: true),
      ], <Transaction>[
        // Rows written before the account was archived.
        tx(income, 'old', irr(500)),
        tx(expense, 'old', irr(70)),
        tx(expense, 'cash', irr(10)),
        // Outside the month, deleted: not in the month rows.
        tx(expense, 'old', irr(9000), occurredOn: '2026-11-30'),
        tx(income, 'old', irr(8000), deleted: true),
      ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.totals, <Money>[irr(90)]);
      expect(b.monthIncome, irr(500));
      expect(b.monthExpense, irr(70 + 10));
    });

    test('T-104: month rows are in the one active currency only; an '
        'archived account of another currency adds no row and no total '
        '(SC-05, MN-06)', () async {
      await e.seed(<Account>[
        account('cash', 1, opening: irr(100)),
        account('wise', 2, opening: usd(1000), archived: true),
      ], <Transaction>[
        tx(income, 'wise', usd(250)),
        tx(expense, 'wise', usd(40)),
        tx(expense, 'cash', irr(10)),
      ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.totals, <Money>[irr(90)]);
      expect(b.monthIncome, irr(0));
      expect(b.monthExpense, irr(10));
    });

    test('T-104: month expense equals GetMonthSpending for the same range '
        'and currency (HM-03 vs HM-04, DD-06)', () async {
      await e.seed(<Account>[
        account('cash', 1, opening: irr(100)),
        account('bank', 2),
        account('old', 3, archived: true),
      ], <Transaction>[
        tx(expense, 'cash', irr(10)),
        tx(expense, 'bank', irr(200)),
        tx(expense, 'old', irr(3000)),
        tx(expense, 'old', irr(40000), deleted: true),
        tx(transfer, 'cash', irr(5), toAccountId: 'bank'),
        tx(income, 'bank', irr(600000)),
        tx(expense, 'cash', irr(7000000), occurredOn: '2027-01-01'),
      ]);
      final HomeBalance b = await e.get(month: december);
      final MonthSpending w = await GetMonthSpending(e.transactions)(
          current: december, currency: Currency.irr);
      expect(b.monthExpense, irr(10 + 200 + 3000));
      expect(w.total, b.monthExpense);
    });

    test('T-104: more rows than one page are all counted', () async {
      const int n = periodSumPageSize * 2 + 7;
      await e.seed(<Account>[
        account('cash', 1),
        account('old', 2, archived: true),
      ], <Transaction>[
        for (int i = 0; i < n; i++)
          tx(i.isEven ? expense : income, i % 3 == 0 ? 'old' : 'cash', irr(1)),
      ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.monthExpense, irr((n + 1) ~/ 2));
      expect(b.monthIncome, irr(n ~/ 2));
    });

    test('no month range ⇒ totals only', () async {
      await e.seed(<Account>[account('cash', 1, opening: irr(100))],
          <Transaction>[tx(income, 'cash', irr(5))]);
      final HomeBalance b = await e.get();
      expect(b.totals, <Money>[irr(105)]);
      expect(b.monthIncome, isNull);
      expect(b.monthExpense, isNull);
    });

    test('SC-05: several currencies ⇒ one total each, in display order of '
        'the first account per currency, no month rows (MN-06)', () async {
      await e.seed(<Account>[
        // Display order: sortOrder, then registration time.
        account('wise', 2, opening: usd(1000), created: 1),
        account('cash', 1, opening: irr(700), created: 2),
        account('bank', 2, opening: irr(300), created: 0),
        account('eur', 3, opening: Money(BigInt.from(5), Currency.eur)),
        account('usd2', 4, opening: usd(1)),
        account('aed', 5, opening: Money(BigInt.from(9), Currency.aed)),
      ], <Transaction>[
        tx(income, 'wise', usd(250)),
        tx(expense, 'bank', irr(100)),
      ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.totals, <Money>[
        irr(700 + 300 - 100),
        usd(1000 + 250 + 1),
        Money(BigInt.from(5), Currency.eur),
        Money(BigInt.from(9), Currency.aed),
      ]);
      expect(b.monthIncome, isNull);
      expect(b.monthExpense, isNull);
    });

    test('I-01: sums near 10^17 rial stay exact (BigInt)', () async {
      final BigInt big = BigInt.parse('99999999999999999'); // 17 digits
      await e.seed(<Account>[
        account('a', 1, opening: Money.rial(big)),
        account('b', 2, opening: Money.rial(big)),
      ], <Transaction>[
        tx(income, 'a', Money.rial(big)),
        tx(expense, 'b', Money.rial(BigInt.one)),
      ]);
      final HomeBalance b = await e.get(month: december);
      expect(b.totals.single.minor.toString(), '299999999999999996');
      expect(b.monthIncome!.minor, big);
      expect(b.monthExpense!.minor, BigInt.one);
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('DateRange', () {
    test('accepts real dates, from ≤ to; bounds inclusive', () {
      final DateRange r = DateRange('2026-02-01', '2026-02-28');
      expect(r.contains('2026-02-01'), isTrue);
      expect(r.contains('2026-02-28'), isTrue);
      expect(r.contains('2026-01-31'), isFalse);
      expect(r.contains('2026-03-01'), isFalse);
      expect(DateRange('2026-02-01', '2026-02-01').contains('2026-02-01'),
          isTrue);
    });

    test('rejects a bad date or from > to', () {
      expect(() => DateRange('2026-02-30', '2026-03-01'), throwsArgumentError);
      expect(() => DateRange('2026-1-01', '2026-03-01'), throwsArgumentError);
      expect(() => DateRange('2026-03-01', 'x'), throwsArgumentError);
      expect(() => DateRange('2026-03-02', '2026-03-01'), throwsArgumentError);
    });
  });

  test('T-104: sumInPeriod refuses a transfer kind (DD-07, I-03)', () {
    expect(
        () => sumInPeriod(InMemoryTransactionRepository(),
            range: december, kind: transfer, currency: Currency.irr),
        throwsArgumentError);
  });

  contract('memory', memoryEnv);
  contract('SQLite', sqliteEnv);
}
