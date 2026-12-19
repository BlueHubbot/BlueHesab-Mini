// T-085: account balance in the domain (DATA_MODEL §1.3, DD-03; I-03, I-07).
//
// Balance = opening + income − expense − transfers out + transfers in, in
// BigInt. A transfer only moves money between two accounts of one currency,
// so the sum of all balances of that currency does not change (I-03).
// Recomputing from the rows is the only source; any later cache must match
// this (I-07).

import '../accounts/account.dart';
import '../money/money.dart';
import 'transaction.dart';

/// The balance of [account] from its opening balance and [transactions].
/// Rows that are deleted or do not touch [account] are ignored; a row whose
/// currency differs from the account's breaks I-04 and throws
/// [TransactionRuleException]. The result may be negative.
Money accountBalance(Account account, Iterable<Transaction> transactions) {
  BigInt minor = account.opening.minor;
  for (final Transaction t in transactions) {
    if (t.isDeleted) {
      continue;
    }
    final bool source = t.accountId == account.id;
    final bool destination = t.toAccountId == account.id;
    if (!source && !destination) {
      continue;
    }
    if (t.currency != account.currency) {
      throw TransactionRuleException('I-04',
          '${t.currency.code} row in a ${account.currency.code} balance');
    }
    final BigInt a = t.amount.minor;
    switch (t.kind) {
      case TransactionKind.income:
        minor += a;
      case TransactionKind.expense:
        minor -= a;
      case TransactionKind.transfer:
        if (source) {
          minor -= a;
        }
        if (destination) {
          minor += a;
        }
    }
  }
  return Money(minor, account.currency);
}
