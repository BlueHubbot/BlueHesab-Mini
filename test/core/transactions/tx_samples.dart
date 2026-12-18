// T-085: synthetic transactions and accounts shared by the transaction
// tests. Not a test file (no `_test` suffix).

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';

const String t0 = '2026-12-18T05:00:00.000Z';

Money irr(int rial) => Money.rial(BigInt.from(rial));

Account sampleAccount(String id,
        {Currency currency = Currency.irr, int opening = 0}) =>
    Account(
      id: id,
      name: id,
      nameNorm: id,
      kind: AccountKind.bank,
      opening: Money(BigInt.from(opening), currency),
      createdAt: t0,
      updatedAt: t0,
    );

Transaction sampleTx(
  String id, {
  TransactionKind kind = TransactionKind.expense,
  Money? amount,
  String accountId = 'a',
  String? toAccountId,
  String? categoryId,
  String occurredOn = '2026-12-18',
  String? note,
  String? noteNorm,
  TransactionOrigin origin = TransactionOrigin.manual,
  String? externalRef,
  String createdAt = t0,
  String? deletedAt,
}) =>
    Transaction(
      id: id,
      kind: kind,
      amount: amount ?? irr(1000),
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      occurredOn: occurredOn,
      note: note,
      noteNorm: noteNorm,
      origin: origin,
      externalRef: externalRef,
      createdAt: createdAt,
      updatedAt: createdAt,
      deletedAt: deletedAt,
    );
