// T-098: SetBudgetLimit, SupersedeBudgetLimit and GetBudgetPeriod on the
// in-memory repositories (MVP_SCOPE F07; MODULE_CONTRACT §6; DATA_MODEL
// DD-07, DD-08, DD-09; I-01, I-06; SD-01). The SQLite adapter waits for
// ESC-021. Synthetic data only.

import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/categories/category.dart';
import 'package:bluehesab_mini/core/categories/category_repository.dart';
import 'package:bluehesab_mini/core/ids/uuid_v7.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:bluehesab_mini/features/budget/budget_limit.dart';
import 'package:bluehesab_mini/features/budget/budget_limit_repository.dart';
import 'package:bluehesab_mini/features/budget/budget_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/transactions/tx_samples.dart';
import 'budget_samples.dart';

const String c0 = '2026-11-01T06:00:00.000Z';

Category category(String id,
        {CategoryKind kind = CategoryKind.expense, String? archivedAt}) =>
    Category(
      id: id,
      kind: kind,
      name: id,
      nameNorm: id,
      iconId: 'generic',
      createdAt: c0,
      updatedAt: c0,
      archivedAt: archivedAt,
    );

Money irrToman(int t) => Money(toman(t), Currency.irr);

/// A clock the test moves by hand.
final class TestClock {
  TestClock(this.now);

  DateTime now;

  DateTime call() => now;
}

void main() {
  late InMemoryBudgetLimitRepository limits;
  late InMemoryCategoryRepository categories;
  late InMemoryTransactionRepository transactions;
  late TestClock clock;
  late SetBudgetLimit setLimit;
  late SupersedeBudgetLimit removeLimit;
  late GetBudgetPeriod getPeriod;

  final DateRange nov = DateRange('2026-11-01', '2026-11-30');
  final DateRange dec = DateRange('2026-12-01', '2026-12-31');
  final DateRange jan = DateRange('2027-01-01', '2027-01-31');

  setUp(() async {
    limits = InMemoryBudgetLimitRepository();
    categories = InMemoryCategoryRepository();
    transactions = InMemoryTransactionRepository();
    clock = TestClock(DateTime.utc(2026, 11, 3, 6));
    setLimit = SetBudgetLimit(limits, categories,
        clock: clock.call, ids: UuidV7(clock: clock.call));
    removeLimit = SupersedeBudgetLimit(limits, clock: clock.call);
    getPeriod = GetBudgetPeriod(limits, transactions, tehranDate);
    for (final Category c in <Category>[
      category('food'),
      category('rent'),
      category('salary', kind: CategoryKind.income),
      category('old', archivedAt: c0),
    ]) {
      await categories.insert(c);
    }
  });

  group('SetBudgetLimit', () {
    test('a first limit starts on the given period start and is active',
        () async {
      final BudgetLimit row = await setLimit(
          limit: irrToman(5000000),
          calendar: BudgetCalendar.jalali,
          currentPeriodStart: '2026-11-01');
      expect(row.scope, BudgetScope.overall);
      expect(row.validFrom, '2026-11-01');
      expect(row.isActive, isTrue);
      expect(row.createdAt, '2026-11-03T06:00:00.000Z');
      expect(row.calendar, BudgetCalendar.jalali);
      expect(limits.rows, <BudgetLimit>[row]);
    });

    test('(a) a change on day 10 stamps the old row with the same instant',
        () async {
      final BudgetLimit first = await setLimit(
          limit: irrToman(5000000),
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-11-01');
      clock.now = DateTime.utc(2026, 12, 10, 6, 0, 0, 250);
      final BudgetLimit second = await setLimit(
          limit: irrToman(6000000),
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-12-01');
      expect(second.validFrom, '2026-12-01');
      expect(second.createdAt, '2026-12-10T06:00:00.250Z');
      final BudgetLimit old =
          limits.rows.singleWhere((BudgetLimit r) => r.id == first.id);
      expect(old.supersededAt, second.createdAt);
      expect(await limits.activeFor(second.key), <BudgetLimit>[second]);

      expect((await getPeriod(period: dec, currency: Currency.irr))
          .overall
          ?.limit, irrToman(6000000));
      expect((await getPeriod(period: nov, currency: Currency.irr))
          .overall
          ?.limit, irrToman(5000000));
    });

    test('(b) two edits in one month: the last one is the month limit',
        () async {
      await setLimit(
          limit: irrToman(5000000),
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-11-01');
      clock.now = DateTime.utc(2026, 12, 10, 6);
      await setLimit(
          limit: irrToman(6000000),
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-12-01');
      clock.now = DateTime.utc(2026, 12, 15, 6);
      final BudgetLimit last = await setLimit(
          limit: irrToman(7000000),
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-12-01');
      expect(limits.rows, hasLength(3));
      expect(limits.rows.where((BudgetLimit r) => r.isActive),
          <BudgetLimit>[last]);
      final BudgetPeriod p =
          await getPeriod(period: dec, currency: Currency.irr);
      expect(p.overall?.limitId, last.id);
      expect((await getPeriod(period: nov, currency: Currency.irr))
          .overall
          ?.limit, irrToman(5000000));
    });

    test('the same limit and calendar change nothing', () async {
      final BudgetLimit first = await setLimit(
          limit: irrToman(5000000),
          calendar: BudgetCalendar.jalali,
          currentPeriodStart: '2026-11-01');
      clock.now = DateTime.utc(2026, 12, 10, 6);
      final BudgetLimit again = await setLimit(
          limit: irrToman(5000000),
          calendar: BudgetCalendar.jalali,
          currentPeriodStart: '2026-12-01');
      expect(again, first);
      expect(limits.rows, <BudgetLimit>[first]);
    });

    test('category limits are separate from the overall one and per currency',
        () async {
      final BudgetLimit overall = await setLimit(
          limit: irrToman(9000000),
          calendar: BudgetCalendar.jalali,
          currentPeriodStart: '2026-11-01');
      final BudgetLimit food = await setLimit(
          limit: irrToman(2000000),
          categoryId: 'food',
          calendar: BudgetCalendar.jalali,
          currentPeriodStart: '2026-11-01');
      final BudgetLimit foodUsd = await setLimit(
          limit: Money(BigInt.from(30000), Currency.usd),
          categoryId: 'food',
          calendar: BudgetCalendar.jalali,
          currentPeriodStart: '2026-11-01');
      expect(food.scope, BudgetScope.category);
      expect(limits.rows.where((BudgetLimit r) => r.isActive),
          unorderedEquals(<BudgetLimit>[overall, food, foodUsd]));
    });

    test('refused: non-positive limit, unknown, income or archived category',
        () async {
      Future<BudgetLimit> attempt({Money? limit, String? categoryId}) =>
          setLimit(
              limit: limit ?? irrToman(1000),
              categoryId: categoryId,
              calendar: BudgetCalendar.jalali,
              currentPeriodStart: '2026-11-01');
      await expectLater(attempt(limit: Money(BigInt.zero, Currency.irr)),
          throwsA(isA<BudgetRuleException>()));
      await expectLater(attempt(limit: Money(-BigInt.one, Currency.irr)),
          throwsA(isA<BudgetRuleException>()));
      await expectLater(attempt(categoryId: 'nope'),
          throwsA(isA<BudgetRuleException>()));
      await expectLater(attempt(categoryId: 'salary'),
          throwsA(isA<BudgetRuleException>()));
      await expectLater(
          attempt(categoryId: 'old'),
          throwsA(isA<BudgetRuleException>()
              .having((BudgetRuleException e) => e.ruleId, 'ruleId', 'SD-01')));
      expect(limits.rows, isEmpty);
    });

    test('a period start that is not a real date is refused', () async {
      await expectLater(
          setLimit(
              limit: irrToman(1000),
              calendar: BudgetCalendar.gregorian,
              currentPeriodStart: '2026-11-31'),
          throwsArgumentError);
      expect(limits.rows, isEmpty);
    });
  });

  group('SupersedeBudgetLimit (D1: from the next period)', () {
    test('(e) the current month keeps the limit, the next has none',
        () async {
      await setLimit(
          limit: irrToman(5000000),
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-11-01');
      clock.now = DateTime.utc(2026, 12, 10, 6);
      const BudgetLimitKey key = BudgetLimitKey(currency: Currency.irr);
      expect(await removeLimit(key), isTrue);
      expect(await limits.activeFor(key), isEmpty);
      expect(limits.rows.single.supersededAt, '2026-12-10T06:00:00.000Z');
      expect((await getPeriod(period: dec, currency: Currency.irr))
          .overall
          ?.limit, irrToman(5000000));
      expect((await getPeriod(period: jan, currency: Currency.irr)).overall,
          isNull);
      expect(await removeLimit(key), isFalse);
      expect(limits.rows, hasLength(1));
    });
  });

  group('replaceActive guards', () {
    test('a replacement of another key or already superseded is refused',
        () async {
      const BudgetLimitKey key = BudgetLimitKey(currency: Currency.irr);
      await expectLater(
          limits.replaceActive(key,
              at: c0,
              replacement: limitRow('x',
                  tomans: 1,
                  categoryId: 'food',
                  validFrom: '2026-11-01',
                  createdAt: c0)),
          throwsA(isA<BudgetRuleException>()));
      await expectLater(
          limits.replaceActive(key,
              at: c0,
              replacement: limitRow('y',
                  tomans: 1,
                  validFrom: '2026-11-01',
                  createdAt: c0,
                  supersededAt: c0)),
          throwsA(isA<BudgetRuleException>()));
      expect(limits.rows, isEmpty);
    });
  });

  group('GetBudgetPeriod', () {
    setUp(() async {
      await setLimit(
          limit: irrToman(9000000),
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-12-01');
      await setLimit(
          limit: irrToman(2000000),
          categoryId: 'food',
          calendar: BudgetCalendar.gregorian,
          currentPeriodStart: '2026-12-01');
      for (final Transaction t in <Transaction>[
        sampleTx('f1',
            amount: irrToman(300000),
            categoryId: 'food',
            occurredOn: '2026-12-01'),
        sampleTx('f2',
            amount: irrToman(450000),
            categoryId: 'food',
            occurredOn: '2026-12-31'),
        sampleTx('r1',
            amount: irrToman(4000000),
            categoryId: 'rent',
            occurredOn: '2026-12-05'),
        sampleTx('n1', amount: irrToman(1000), occurredOn: '2026-12-06'),
        // Not counted: deleted, income, transfer, other currency, outside.
        sampleTx('del',
            amount: irrToman(999),
            categoryId: 'food',
            occurredOn: '2026-12-07',
            deletedAt: '2026-12-08T06:00:00.000Z'),
        sampleTx('inc',
            kind: TransactionKind.income,
            amount: irrToman(50000000),
            categoryId: 'salary',
            occurredOn: '2026-12-01'),
        sampleTx('tr',
            kind: TransactionKind.transfer,
            amount: irrToman(700000),
            toAccountId: 'b',
            occurredOn: '2026-12-09'),
        sampleTx('usd',
            amount: Money(BigInt.from(1200), Currency.usd),
            categoryId: 'food',
            occurredOn: '2026-12-10'),
        sampleTx('nov',
            amount: irrToman(888),
            categoryId: 'food',
            occurredOn: '2026-11-30'),
        sampleTx('jan',
            amount: irrToman(777),
            categoryId: 'food',
            occurredOn: '2027-01-01'),
      ]) {
        await transactions.insert(t);
      }
    });

    test('overall and category lines with their spent amounts', () async {
      final BudgetPeriod p =
          await getPeriod(period: dec, currency: Currency.irr);
      expect(p.period, dec);
      expect(p.totalSpent, irrToman(300000 + 450000 + 4000000 + 1000));
      expect(p.overall?.limit, irrToman(9000000));
      expect(p.overall?.spent, p.totalSpent);
      expect(p.categories, hasLength(1));
      final BudgetLine food = p.categories.single;
      expect(food.key,
          const BudgetLimitKey(categoryId: 'food', currency: Currency.irr));
      expect(food.limit, irrToman(2000000));
      expect(food.spent, irrToman(750000));
    });

    test('a period before the first limit has spending but no lines',
        () async {
      final BudgetPeriod p =
          await getPeriod(period: nov, currency: Currency.irr);
      expect(p.overall, isNull);
      expect(p.categories, isEmpty);
      expect(p.totalSpent, irrToman(888));
    });

    test('another currency only sees its own rows', () async {
      final BudgetPeriod p =
          await getPeriod(period: dec, currency: Currency.usd);
      expect(p.overall, isNull);
      expect(p.categories, isEmpty);
      expect(p.totalSpent, Money(BigInt.from(1200), Currency.usd));
    });

    test('pages past the page size are all summed', () async {
      for (int i = 0; i < budgetPeriodPageSize + 5; i++) {
        await transactions.insert(sampleTx('bulk$i',
            amount: irrToman(1),
            categoryId: 'food',
            occurredOn: '2026-12-20',
            createdAt: '2026-12-20T06:00:00.${i.toString().padLeft(3, '0')}Z'));
      }
      final BudgetPeriod p =
          await getPeriod(period: dec, currency: Currency.irr);
      expect(p.categories.single.spent,
          irrToman(750000 + budgetPeriodPageSize + 5));
    });
  });
}
