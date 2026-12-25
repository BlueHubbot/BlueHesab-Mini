// T-098: the DD-09 effective-limit rule (ESC-020 → ADVISOR_REPLY-020
// vectors a–d; T-098 D1 vector e) and the row shape of `m_budget_limits`.
// Synthetic data only.

import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/features/budget/budget_limit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'budget_samples.dart';

const BudgetLimitKey overallIrr = BudgetLimitKey(currency: Currency.irr);
const BudgetLimitKey foodIrr =
    BudgetLimitKey(categoryId: 'food', currency: Currency.irr);

BudgetLimit? effective(List<BudgetLimit> rows, String periodStart,
        {BudgetLimitKey key = overallIrr,
        LocalDateOf localDateOf = tehranDate}) =>
    effectiveBudgetLimit(rows,
        key: key, periodStart: periodStart, localDateOf: localDateOf);

void main() {
  group('DD-09 effective limit', () {
    test('(a) a change on day 10 applies to the current month only', () {
      final List<BudgetLimit> rows = <BudgetLimit>[
        limitRow('r1',
            tomans: 5000000,
            validFrom: '2026-11-01',
            createdAt: '2026-11-03T06:00:00.000Z',
            supersededAt: '2026-12-10T06:00:00.000Z'),
        limitRow('r2',
            tomans: 6000000,
            validFrom: '2026-12-01',
            createdAt: '2026-12-10T06:00:00.000Z'),
      ];
      expect(effective(rows, '2026-12-01')?.id, 'r2');
      expect(effective(rows, '2027-01-01')?.id, 'r2');
      expect(effective(rows, '2026-11-01')?.id, 'r1');
      expect(effective(rows, '2026-10-01'), isNull);
    });

    test('(b) two edits in the same month: the last edit wins', () {
      final List<BudgetLimit> rows = <BudgetLimit>[
        limitRow('r3',
            tomans: 7000000,
            validFrom: '2026-12-01',
            createdAt: '2026-12-15T06:00:00.000Z'),
        limitRow('r1',
            tomans: 5000000,
            validFrom: '2026-11-01',
            createdAt: '2026-11-03T06:00:00.000Z',
            supersededAt: '2026-12-10T06:00:00.000Z'),
        limitRow('r2',
            tomans: 6000000,
            validFrom: '2026-12-01',
            createdAt: '2026-12-10T06:00:00.000Z',
            supersededAt: '2026-12-15T06:00:00.000Z'),
      ];
      expect(effective(rows, '2026-12-01')?.id, 'r3');
      expect(effective(rows, '2026-11-01')?.id, 'r1');
    });

    test('(c) equal valid_from and created_at: the greatest id decides', () {
      final BudgetLimit a = limitRow('0193c2d4-0000-7000-8000-00000000000a',
          tomans: 1000,
          validFrom: '2026-12-01',
          createdAt: '2026-12-10T06:00:00.000Z');
      final BudgetLimit b = limitRow('0193c2d4-0000-7000-8000-00000000000b',
          tomans: 2000,
          validFrom: '2026-12-01',
          createdAt: '2026-12-10T06:00:00.000Z');
      expect(effective(<BudgetLimit>[a, b], '2026-12-01'), b);
      expect(effective(<BudgetLimit>[b, a], '2026-12-01'), b);
    });

    group('(d) Jalali month boundary, stamp near Tehran midnight', () {
      // Azar 1405 starts 2026-11-22, Dey 1405 2026-12-22, Bahman 1405
      // 2027-01-21 (Gregorian reference dates, DT-B; the date layer
      // computes them, this test only uses them).
      const String azar = '2026-11-22';
      const String dey = '2026-12-22';
      const String bahman = '2027-01-21';

      test('removed at 00:15 Tehran on Dey 1: Dey keeps the limit', () {
        // 2026-12-21T20:45Z is 2026-12-22 00:15 in Tehran (Dey 1) but still
        // 2026-12-21 in UTC.
        final List<BudgetLimit> rows = <BudgetLimit>[
          limitRow('r1',
              tomans: 5000000,
              calendar: BudgetCalendar.jalali,
              validFrom: azar,
              createdAt: '2026-11-22T06:00:00.000Z',
              supersededAt: '2026-12-21T20:45:00.000Z'),
        ];
        expect(effective(rows, azar)?.id, 'r1');
        expect(effective(rows, dey)?.id, 'r1');
        expect(effective(rows, bahman), isNull);
        // The UTC date would wrongly drop it from Dey.
        expect(effective(rows, dey, localDateOf: utcDate), isNull);
      });

      test('changed at 23:45 Tehran on Azar 30: Azar and Dey use the new row',
          () {
        // 2026-12-21T20:15Z is 2026-12-21 23:45 in Tehran (Azar 30): the
        // current period is Azar, so the new row starts on Azar 1.
        final List<BudgetLimit> rows = <BudgetLimit>[
          limitRow('r1',
              tomans: 5000000,
              calendar: BudgetCalendar.jalali,
              validFrom: azar,
              createdAt: '2026-11-22T06:00:00.000Z',
              supersededAt: '2026-12-21T20:15:00.000Z'),
          limitRow('r2',
              tomans: 6000000,
              calendar: BudgetCalendar.jalali,
              validFrom: azar,
              createdAt: '2026-12-21T20:15:00.000Z'),
        ];
        expect(effective(rows, azar)?.id, 'r2');
        expect(effective(rows, dey)?.id, 'r2');
        expect(tehranDate('2026-12-21T20:15:00.000Z'), '2026-12-21');
        expect(tehranDate('2026-12-21T20:45:00.000Z'), '2026-12-22');
      });
    });

    test('(e) D1: a removal keeps the current month, not the next', () {
      final List<BudgetLimit> rows = <BudgetLimit>[
        limitRow('r1',
            tomans: 5000000,
            validFrom: '2026-11-01',
            createdAt: '2026-11-03T06:00:00.000Z',
            supersededAt: '2026-12-10T06:00:00.000Z'),
      ];
      expect(effective(rows, '2026-11-01')?.id, 'r1');
      expect(effective(rows, '2026-12-01')?.id, 'r1');
      expect(effective(rows, '2027-01-01'), isNull);
    });

    test('rows of another category or currency are ignored', () {
      final List<BudgetLimit> rows = <BudgetLimit>[
        limitRow('overall',
            tomans: 9000000,
            validFrom: '2026-12-01',
            createdAt: '2026-12-01T06:00:00.000Z'),
        limitRow('usd',
            tomans: 50000,
            currency: Currency.usd,
            validFrom: '2026-12-01',
            createdAt: '2026-12-01T06:00:00.000Z'),
        limitRow('rent',
            tomans: 1000,
            categoryId: 'rent',
            validFrom: '2026-12-01',
            createdAt: '2026-12-01T06:00:00.000Z'),
        limitRow('food',
            tomans: 2000,
            categoryId: 'food',
            validFrom: '2026-12-01',
            createdAt: '2026-12-01T06:00:00.000Z'),
      ];
      expect(effective(rows, '2026-12-01')?.id, 'overall');
      expect(effective(rows, '2026-12-01', key: foodIrr)?.id, 'food');
      expect(
          effective(rows, '2026-12-01',
                  key: const BudgetLimitKey(currency: Currency.usd))
              ?.id,
          'usd');
      expect(
          effective(rows, '2026-12-01',
              key: const BudgetLimitKey(
                  categoryId: 'food', currency: Currency.usd)),
          isNull);
    });

    test('a row that starts after the period is not a candidate', () {
      final List<BudgetLimit> rows = <BudgetLimit>[
        limitRow('next',
            tomans: 1000,
            validFrom: '2027-01-01',
            createdAt: '2026-12-01T06:00:00.000Z'),
      ];
      expect(effective(rows, '2026-12-01'), isNull);
      expect(effective(rows, '2027-01-01')?.id, 'next');
    });

    test('a period start that is not a real date is refused', () {
      expect(() => effective(const <BudgetLimit>[], '2026-02-30'),
          throwsArgumentError);
      expect(() => effective(const <BudgetLimit>[], '1405-10-01x'),
          throwsArgumentError);
    });
  });

  group('row shape (DATA_MODEL §5)', () {
    test('a valid row passes', () {
      checkBudgetLimitShape(limitRow('ok',
          tomans: 1,
          validFrom: '2026-12-01',
          createdAt: '2026-12-01T06:00:00.000Z'));
    });

    test('non-positive limit, empty ids and bad dates are refused', () {
      BudgetLimit bad({
        String id = 'x',
        BigInt? minor,
        String? categoryId,
        String validFrom = '2026-12-01',
      }) =>
          BudgetLimit(
            id: id,
            categoryId: categoryId,
            limit: Money(minor ?? BigInt.one, Currency.irr),
            calendar: BudgetCalendar.jalali,
            validFrom: validFrom,
            createdAt: '2026-12-01T06:00:00.000Z',
          );
      for (final BudgetLimit row in <BudgetLimit>[
        bad(minor: BigInt.zero),
        bad(minor: -BigInt.one),
        bad(id: ''),
        bad(categoryId: ''),
        bad(validFrom: '2026-13-01'),
        bad(validFrom: '1405/10/01'),
      ]) {
        expect(() => checkBudgetLimitShape(row),
            throwsA(isA<BudgetRuleException>()),
            reason: row.toString());
      }
    });

    test('scope follows category_id; stored codes round-trip', () {
      expect(overallIrr.scope, BudgetScope.overall);
      expect(foodIrr.scope, BudgetScope.category);
      for (final BudgetScope s in BudgetScope.values) {
        expect(BudgetScope.fromCode(s.code), s);
      }
      for (final BudgetCalendar c in BudgetCalendar.values) {
        expect(BudgetCalendar.fromCode(c.code), c);
      }
      expect(BudgetScope.fromCode('monthly'), isNull);
      expect(BudgetCalendar.fromCode('hijri'), isNull);
    });
  });
}
