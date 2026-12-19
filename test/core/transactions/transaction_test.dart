// T-085: transaction shape rules (DATA_MODEL §5 CHECKs, DD-02, DT-B, NT-01)
// and I-04. Synthetic data only.

import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import 'tx_samples.dart';

Matcher breaks(String rule) => throwsA(isA<TransactionRuleException>()
    .having((TransactionRuleException e) => e.rule, 'rule', rule));

void main() {
  group('checkTransactionShape', () {
    test('valid expense, income, transfer and 18-digit amount pass', () {
      checkTransactionShape(sampleTx('1'));
      checkTransactionShape(sampleTx('2', kind: TransactionKind.income));
      checkTransactionShape(sampleTx('3',
          kind: TransactionKind.transfer, toAccountId: 'b'));
      checkTransactionShape(sampleTx('4', amount: Money.rial(Money.maxAbsMinor)));
      checkTransactionShape(sampleTx('5', categoryId: 'c', note: 'x', noteNorm: 'x'));
    });

    test('DD-02: zero and negative amounts', () {
      expect(() => checkTransactionShape(sampleTx('1', amount: irr(0))),
          breaks('DD-02'));
      expect(() => checkTransactionShape(sampleTx('1', amount: irr(-5))),
          breaks('DD-02'));
    });

    test('§5: to_account exactly for a transfer; a transfer has no category',
        () {
      expect(
          () => checkTransactionShape(
              sampleTx('1', kind: TransactionKind.transfer)),
          breaks('DATA_MODEL §5'));
      expect(() => checkTransactionShape(sampleTx('1', toAccountId: 'b')),
          breaks('DATA_MODEL §5'));
      expect(
          () => checkTransactionShape(sampleTx('1',
              kind: TransactionKind.transfer,
              toAccountId: 'b',
              categoryId: 'c')),
          breaks('DATA_MODEL §5'));
    });

    test('I-04: a transfer to the same account', () {
      expect(
          () => checkTransactionShape(sampleTx('1',
              kind: TransactionKind.transfer, toAccountId: 'a')),
          breaks('I-04'));
    });

    test('DT-B: occurred_on is a real yyyy-MM-dd date', () {
      for (final String bad in <String>[
        '2026-02-30',
        '2026-13-01',
        '18-12-2026',
        '2026-12-18T00:00',
        '1405-09-27x',
        '',
      ]) {
        expect(() => checkTransactionShape(sampleTx('1', occurredOn: bad)),
            breaks('DT-B'),
            reason: bad);
      }
      checkTransactionShape(sampleTx('1', occurredOn: '2028-02-29'));
    });

    test('NT-01: trimmed, non-empty, at most 200 characters', () {
      final String max = 'n' * maxNoteLength;
      checkTransactionShape(sampleTx('1', note: max, noteNorm: max));
      for (final String bad in <String>[' a', 'a ', '', '${max}n']) {
        expect(
            () => checkTransactionShape(
                sampleTx('1', note: bad, noteNorm: bad.trim())),
            breaks('NT-01'),
            reason: '"$bad"');
      }
      expect(() => checkTransactionShape(sampleTx('1', note: 'a')),
          breaks('DATA_MODEL §5'));
      expect(() => checkTransactionShape(sampleTx('1', noteNorm: 'a')),
          breaks('DATA_MODEL §5'));
    });
  });

  group('checkTransactionAccounts (I-04)', () {
    test('same currency passes, for an expense and a transfer', () {
      checkTransactionAccounts(sampleTx('1'), sampleAccount('a'), null);
      checkTransactionAccounts(
          sampleTx('2', kind: TransactionKind.transfer, toAccountId: 'b'),
          sampleAccount('a'),
          sampleAccount('b'));
    });

    test('transaction currency differs from the account', () {
      expect(
          () => checkTransactionAccounts(
              sampleTx('1', amount: Money(BigInt.from(100), Currency.usd)),
              sampleAccount('a'),
              null),
          breaks('I-04'));
    });

    test('transfer between accounts of different currencies', () {
      expect(
          () => checkTransactionAccounts(
              sampleTx('1', kind: TransactionKind.transfer, toAccountId: 'b'),
              sampleAccount('a'),
              sampleAccount('b', currency: Currency.usd)),
          breaks('I-04'));
    });

    test('accounts that are not the transaction\'s are a programming error',
        () {
      expect(
          () => checkTransactionAccounts(
              sampleTx('1'), sampleAccount('z'), null),
          throwsArgumentError);
    });
  });

  test('codes round-trip for every kind and origin', () {
    for (final TransactionKind k in TransactionKind.values) {
      expect(TransactionKind.fromCode(k.code), k);
    }
    for (final TransactionOrigin o in TransactionOrigin.values) {
      expect(TransactionOrigin.fromCode(o.code), o);
    }
    expect(TransactionOrigin.values.map((TransactionOrigin o) => o.code),
        <String>['manual', 'sms', 'import', 'assistant']);
    expect(TransactionKind.fromCode('refund'), isNull);
  });

  test('order: occurred_on, then created_at, then id', () {
    final List<Transaction> rows = <Transaction>[
      sampleTx('b', occurredOn: '2026-12-18'),
      sampleTx('a', occurredOn: '2026-12-18'),
      sampleTx('z', occurredOn: '2026-12-17'),
      sampleTx('c',
          occurredOn: '2026-12-18', createdAt: '2026-12-18T04:00:00.000Z'),
    ]..sort(compareTransactionOrder);
    expect(rows.map((Transaction t) => t.id), <String>['z', 'c', 'a', 'b']);
  });
}
