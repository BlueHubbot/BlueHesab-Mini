// T-085: one contract suite on the in-memory and the SQLite transaction
// repository (DATA_MODEL §5, DD-02, I-01, I-06); restart from the same file
// on SQLite. Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'tx_samples.dart';

const String t1 = '2026-12-18T06:00:00.000Z';
const String t2 = '2026-12-18T07:00:00.000Z';

void repositoryContract(
  String name,
  Future<(TransactionRepository, Future<void> Function())> Function() open,
) {
  group('TransactionRepository: $name', () {
    late TransactionRepository repo;
    late Future<void> Function() close;
    setUp(() async => (repo, close) = await open());
    tearDown(() => close());

    test('insert then byId returns an equal row; 18 digits survive (I-01)',
        () async {
      final Transaction t = sampleTx('t1',
          amount: Money.rial(Money.maxAbsMinor),
          note: 'note',
          noteNorm: 'note',
          origin: TransactionOrigin.sms,
          externalRef: 'ab' * 32);
      await repo.insert(t);
      expect(await repo.byId('t1'), t);
      expect((await repo.byId('t1'))!.amount.minor.toString(), '9' * 18);
      expect(await repo.byId('none'), isNull);
    });

    test('a two-decimal currency round-trips', () async {
      final Transaction t = sampleTx('u1',
          accountId: 'usd', amount: Money(BigInt.from(1999), Currency.usd));
      await repo.insert(t);
      expect(await repo.byId('u1'), t);
    });

    test('a bad shape is refused and nothing is stored', () async {
      await expectLater(repo.insert(sampleTx('bad', amount: irr(0))),
          throwsA(isA<TransactionRuleException>()));
      expect(await repo.byId('bad'), isNull);
    });

    test('listForAccount: own rows and transfers in/out, ordered, others '
        'excluded', () async {
      await repo.insert(sampleTx('late', occurredOn: '2026-12-19'));
      await repo.insert(sampleTx('in',
          kind: TransactionKind.transfer, accountId: 'b', toAccountId: 'a'));
      await repo.insert(sampleTx('out',
          kind: TransactionKind.transfer,
          toAccountId: 'b',
          occurredOn: '2026-12-17'));
      await repo.insert(sampleTx('other', accountId: 'b'));
      expect((await repo.listForAccount('a')).map((Transaction t) => t.id),
          <String>['out', 'in', 'late']);
      expect((await repo.listForAccount('b')).map((Transaction t) => t.id),
          <String>['out', 'in', 'other']);
    });

    test('I-06: soft delete hides the row from lists, keeps it, and a '
        'second call changes nothing', () async {
      await repo.insert(sampleTx('t1'));
      await repo.insert(sampleTx('t2'));
      await repo.softDelete('t1', t1);
      await repo.softDelete('t1', t2);
      await repo.softDelete('unknown', t2);
      expect((await repo.listForAccount('a')).map((Transaction t) => t.id),
          <String>['t2']);
      final Transaction? kept = await repo.byId('t1');
      expect(kept, isNotNull);
      expect(kept!.deletedAt, t1);
      expect(kept.updatedAt, t1);
      expect(kept, sampleTx('t1').softDeleted(t1));
    });
  });
}

Future<void> seedAccounts(AppDatabase db) async {
  final SqliteAccountRepository accounts = SqliteAccountRepository(db);
  await accounts.insert(sampleAccount('a'));
  await accounts.insert(sampleAccount('b'));
  await accounts.insert(sampleAccount('usd', currency: Currency.usd));
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  repositoryContract('memory', () async {
    return (InMemoryTransactionRepository(), () async {});
  });

  repositoryContract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await seedAccounts(db);
    return (SqliteTransactionRepository(db), db.close);
  });

  group('SQLite only', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('t085_tx_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('rows survive a restart from the same file', () async {
      final File file = File('${dir.path}/app.sqlite');
      final AppDatabase first = openAppDatabase(file);
      await seedAccounts(first);
      final Transaction t = sampleTx('t1', amount: irr(123456789));
      await SqliteTransactionRepository(first).insert(t);
      await first.close();

      final AppDatabase second = openAppDatabase(file);
      expect(await SqliteTransactionRepository(second).byId('t1'), t);
      await second.close();
    });

    test('DD-02: the stored amount is canonical decimal TEXT', () async {
      final AppDatabase db = openInMemoryAppDatabase();
      await seedAccounts(db);
      await SqliteTransactionRepository(db).insert(sampleTx('t1', amount: irr(5000)));
      final QueryRow r = await db
          .customSelect('SELECT amount_minor, typeof(amount_minor) AS ty '
              "FROM transactions WHERE id = 't1'")
          .getSingle();
      expect(r.read<String>('amount_minor'), '5000');
      expect(r.read<String>('ty'), 'text');
      await db.close();
    });

    test('foreign key backstop: an unknown account is refused', () async {
      final AppDatabase db = openInMemoryAppDatabase();
      await expectLater(
          SqliteTransactionRepository(db).insert(sampleTx('t1')),
          throwsA(isA<Exception>()));
      await db.close();
    });
  });

  test('sampleAccount helper builds active accounts', () {
    expect(sampleAccount('a').isActive, isTrue);
    expect(sampleAccount('a').kind, AccountKind.bank);
  });
}
