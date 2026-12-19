// T-085: account balance (DATA_MODEL §1.3, DD-03; I-03, I-07). Synthetic
// data only.

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/transactions/account_balance.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import 'tx_samples.dart';

void main() {
  final Account a = sampleAccount('a', opening: 10000);
  final Account b = sampleAccount('b', opening: -2500);

  final List<Transaction> rows = <Transaction>[
    sampleTx('i', kind: TransactionKind.income, amount: irr(7000)),
    sampleTx('e', amount: irr(3000)),
    sampleTx('ab',
        kind: TransactionKind.transfer, toAccountId: 'b', amount: irr(4000)),
    sampleTx('ba',
        kind: TransactionKind.transfer,
        accountId: 'b',
        toAccountId: 'a',
        amount: irr(500)),
    sampleTx('be', accountId: 'b', amount: irr(100)),
    sampleTx('gone', amount: irr(999999), deletedAt: t0),
  ];

  test('I-07: opening + income − expense − out + in', () {
    expect(accountBalance(a, rows), irr(10000 + 7000 - 3000 - 4000 + 500));
    expect(accountBalance(b, rows), irr(-2500 + 4000 - 500 - 100));
  });

  test('no rows: the opening balance', () {
    expect(accountBalance(a, const <Transaction>[]), irr(10000));
  });

  test('I-03: transfers leave the sum of balances unchanged', () {
    final List<Transaction> transfers = rows
        .where((Transaction t) => t.kind == TransactionKind.transfer)
        .toList();
    final BigInt before = a.opening.minor + b.opening.minor;
    final BigInt after =
        accountBalance(a, transfers).minor + accountBalance(b, transfers).minor;
    expect(after, before);
  });

  test('I-06: a deleted row does not count', () {
    expect(accountBalance(a, <Transaction>[rows.last]), irr(10000));
  });

  test('a negative balance is allowed', () {
    expect(accountBalance(sampleAccount('a'), <Transaction>[sampleTx('e')]),
        irr(-1000));
  });

  test('I-01: 18-digit amounts stay exact (no double)', () {
    final Money max = Money.rial(Money.maxAbsMinor);
    final Account big =
        Account(
          id: 'a',
          name: 'a',
          nameNorm: 'a',
          kind: AccountKind.bank,
          opening: Money.rial(-Money.maxAbsMinor),
          createdAt: t0,
          updatedAt: t0,
        );
    expect(accountBalance(big, <Transaction>[
      sampleTx('i', kind: TransactionKind.income, amount: max),
      sampleTx('e', amount: irr(1)),
    ]), irr(-1));
  });

  test('I-04: a row in another currency throws', () {
    expect(
        () => accountBalance(a, <Transaction>[
              sampleTx('u', amount: Money(BigInt.one, Currency.usd)),
            ]),
        throwsA(isA<TransactionRuleException>()));
  });
}
