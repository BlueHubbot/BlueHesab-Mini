// T-096: monthComparisonPercent and GetMonthSpending on the in-memory and
// the SQLite repositories (HM-04; DATA_MODEL DD-03, DD-06, DD-07, DD-08,
// DD-11; I-01, I-03, I-06, I-08). Synthetic data only.

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/balance/month_spending.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import '../transactions/tx_samples.dart';

/// Toman → rial (the stored unit, DD-01).
BigInt toman(int t) => BigInt.from(t) * BigInt.from(10);

const String archiveStamp = '2026-12-20T05:00:00.000Z';

typedef Stores = (
  TransactionRepository,
  AccountRepository,
  Future<void> Function(),
);

void spendingContract(String name, Future<Stores> Function() open) {
  group('GetMonthSpending: $name', () {
    late TransactionRepository repo;
    late AccountRepository accounts;
    late Future<void> Function() close;
    late GetMonthSpending spending;
    final DateRange dec = DateRange('2026-12-01', '2026-12-18');
    final DateRange nov = DateRange('2026-11-01', '2026-11-18');

    setUp(() async {
      (repo, accounts, close) = await open();
      for (final Account x in <Account>[
        sampleAccount('a'),
        sampleAccount('b'),
        sampleAccount('old'),
        sampleAccount('usd', currency: Currency.usd),
      ]) {
        await accounts.insert(x);
      }
      spending = GetMonthSpending(repo);
    });
    tearDown(() => close());

    test('only non-deleted IRR expense rows inside the period count',
        () async {
      for (final Transaction t in <Transaction>[
        sampleTx('e1', amount: irr(1000), occurredOn: '2026-12-01'),
        sampleTx('e2', amount: irr(2000), occurredOn: '2026-12-18'),
        sampleTx('e3', amount: irr(400), accountId: 'b'),
        // Not counted:
        sampleTx('in', kind: TransactionKind.income, amount: irr(9000)),
        sampleTx('tr',
            kind: TransactionKind.transfer,
            toAccountId: 'b',
            amount: irr(7000)),
        sampleTx('del', amount: irr(5000), deletedAt: archiveStamp),
        sampleTx('late', amount: irr(6000), occurredOn: '2026-12-19'),
        sampleTx('early', amount: irr(8000), occurredOn: '2026-11-30'),
        sampleTx('usd',
            amount: Money(BigInt.from(300), Currency.usd), accountId: 'usd'),
      ]) {
        await repo.insert(t);
      }
      final MonthSpending r =
          await spending(current: dec, currency: Currency.irr);
      expect(r.total, irr(3400)); // I-03, I-06, I-08, SC-05
      expect(r.changePercent, isNull);
      final MonthSpending u =
          await spending(current: dec, currency: Currency.usd);
      expect(u.total, Money(BigInt.from(300), Currency.usd));
    });

    test('DD-06: an archived account keeps its expense rows in the total',
        () async {
      await repo.insert(sampleTx('o1', amount: irr(700), accountId: 'old'));
      await accounts.archive('old', archiveStamp);
      final MonthSpending r =
          await spending(current: dec, currency: Currency.irr);
      expect(r.total, irr(700));
    });

    test('DD-11 vector: 1,760,000 vs 2,000,000 toman is 12 % less', () async {
      await repo.insert(sampleTx('cur',
          amount: Money.rial(toman(1760000)), occurredOn: '2026-12-10'));
      await repo.insert(sampleTx('prev',
          amount: Money.rial(toman(2000000)), occurredOn: '2026-11-10'));
      // Outside the same-days period of November: never counted.
      await repo.insert(sampleTx('prev-late',
          amount: Money.rial(toman(500000)), occurredOn: '2026-11-25'));
      final MonthSpending r = await spending(
          current: dec, previous: nov, currency: Currency.irr);
      expect(r.total, Money.rial(toman(1760000)));
      expect(r.changePercent, BigInt.from(-12));
    });

    test('HM-04: no expense in the previous period hides the line', () async {
      await repo.insert(sampleTx('cur', amount: irr(1000)));
      await repo.insert(sampleTx('prev-income',
          kind: TransactionKind.income,
          amount: irr(1000),
          occurredOn: '2026-11-05'));
      final MonthSpending r = await spending(
          current: dec, previous: nov, currency: Currency.irr);
      expect(r, MonthSpending(irr(1000)));
    });

    test('more rows than one page are all summed', () async {
      const int n = monthSpendingPageSize * 2 + 50;
      for (int i = 0; i < n; i++) {
        await repo.insert(sampleTx('p${i.toString().padLeft(4, '0')}',
            amount: irr(1 + i % 7),
            occurredOn: '2026-12-${(1 + i % 18).toString().padLeft(2, '0')}'));
      }
      BigInt expected = BigInt.zero;
      for (int i = 0; i < n; i++) {
        expected += BigInt.from(1 + i % 7);
      }
      final MonthSpending r =
          await spending(current: dec, currency: Currency.irr);
      expect(r.total, Money.rial(expected));
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('monthComparisonPercent (DD-11)', () {
    test('vector: 12.5 % less rounds to 12 on the magnitude', () {
      expect(monthComparisonPercent(toman(1760000), toman(2000000)),
          BigInt.from(-12));
    });

    test('half up on the magnitude, both signs', () {
      expect(monthComparisonPercent(toman(2250000), toman(2000000)),
          BigInt.from(13));
      expect(monthComparisonPercent(toman(1750000), toman(2000000)),
          BigInt.from(-13));
      expect(monthComparisonPercent(BigInt.from(1005), BigInt.from(1000)),
          BigInt.one);
      expect(monthComparisonPercent(BigInt.from(995), BigInt.from(1000)),
          -BigInt.one);
    });

    test('hidden: previous is not positive, or the rounded value is 0', () {
      expect(monthComparisonPercent(BigInt.from(500), BigInt.zero), isNull);
      expect(monthComparisonPercent(BigInt.zero, BigInt.zero), isNull);
      expect(monthComparisonPercent(BigInt.from(1000), BigInt.from(1000)),
          isNull);
      expect(monthComparisonPercent(BigInt.from(1004), BigInt.from(1000)),
          isNull);
      expect(monthComparisonPercent(BigInt.from(996), BigInt.from(1000)),
          isNull);
    });

    test('no current expense at all is 100 % less', () {
      expect(monthComparisonPercent(BigInt.zero, BigInt.from(1000)),
          BigInt.from(-100));
    });

    test('I-01: 18 digits against 1 rial is exact (beyond 64 bits)', () {
      final BigInt max18 = BigInt.parse('999999999999999999');
      final BigInt expected =
          (BigInt.two * (max18 - BigInt.one) * BigInt.from(100) + BigInt.one) ~/
              BigInt.two;
      expect(monthComparisonPercent(max18, BigInt.one), expected);
      expect(expected > BigInt.parse('9223372036854775807'), isTrue);
    });
  });

  spendingContract('memory', () async {
    return (
      InMemoryTransactionRepository(),
      InMemoryAccountRepository(),
      () async {},
    );
  });

  spendingContract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    return (
      SqliteTransactionRepository(db),
      SqliteAccountRepository(db),
      db.close,
    );
  });
}
