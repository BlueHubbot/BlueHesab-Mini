// T-090: EditAccount and ArchiveAccount (MVP-F04; SD-05, QX-21; DD-06, DD-08;
// I-04, I-07). One suite runs on the in-memory and the SQLite repositories;
// restart from the same file on SQLite. Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/account_use_cases.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

const String t0 = '2026-12-21T04:00:00.000Z';
const String t1 = '2026-12-21T05:00:00.000Z';
const String t2 = '2026-12-21T06:00:00.000Z';

DateTime Function() clockAt(String instant) => () => DateTime.parse(instant);

Account stored(String id, String name,
        {AccountKind kind = AccountKind.cash,
        Money? opening,
        String? archivedAt,
        String? deletedAt}) =>
    Account(
      id: id,
      name: name,
      nameNorm: name.toLowerCase(),
      kind: kind,
      opening: opening ?? Money.rial(BigInt.zero),
      createdAt: t0,
      updatedAt: t0,
      archivedAt: archivedAt,
      deletedAt: deletedAt,
    );

typedef Repos = (
  AccountRepository,
  TransactionRepository,
  Future<void> Function()
);

void contract(String name, Future<Repos> Function() open) {
  group('EditAccount and ArchiveAccount: $name', () {
    late AccountRepository accounts;
    late TransactionRepository transactions;
    late Future<void> Function() close;
    late EditAccount edit;
    late ArchiveAccount archive;
    setUp(() async {
      (accounts, transactions, close) = await open();
      edit = EditAccount(accounts, clock: clockAt(t1));
      archive = ArchiveAccount(accounts, clock: clockAt(t1));
    });
    tearDown(() => close());

    test('edit: trimmed name, its norm, kind and updated_at change; id, '
        'opening, currency, order and created_at do not', () async {
      final Money opening = Money(Money.maxAbsMinor, Currency.usd);
      await accounts.insert(stored('a', 'Wallet', opening: opening));
      final Account after =
          await edit(id: 'a', name: '  Main BANK ', kind: AccountKind.bank);
      expect(
          after,
          Account(
            id: 'a',
            name: 'Main BANK',
            nameNorm: 'main bank',
            kind: AccountKind.bank,
            opening: opening,
            createdAt: t0,
            updatedAt: t1,
          ));
      expect(await accounts.byId('a'), after);
      expect(await accounts.listActive(), <Account>[after]);
    });

    test('edit: a blank name is refused and nothing changes (SD-05)',
        () async {
      final Account before = stored('a', 'Wallet');
      await accounts.insert(before);
      for (final String blank in <String>['', '   ', '\u200C']) {
        await expectLater(edit(id: 'a', name: blank, kind: AccountKind.bank),
            throwsA(isA<BlankAccountNameException>()));
      }
      expect(await accounts.byId('a'), before);
    });

    test('edit: the normalised name of another active account is refused and '
        'nothing changes (QX-21)', () async {
      final Account before = stored('a', 'Wallet');
      await accounts.insert(before);
      await accounts.insert(stored('b', 'Bank'));
      await expectLater(edit(id: 'a', name: ' BANK ', kind: AccountKind.bank),
          throwsA(isA<DuplicateAccountNameException>()));
      expect(await accounts.byId('a'), before);
    });

    test('edit: its own name in another case, or the name of an archived or '
        'deleted account, is allowed (SD-05)', () async {
      await accounts.insert(stored('a', 'Wallet'));
      await accounts.insert(stored('b', 'Old', archivedAt: t0));
      await accounts.insert(stored('c', 'Gone', deletedAt: t0));
      expect(
          (await edit(id: 'a', name: 'WALLET', kind: AccountKind.cash)).name,
          'WALLET');
      expect((await edit(id: 'a', name: 'Old', kind: AccountKind.cash)).name,
          'Old');
      expect((await edit(id: 'a', name: 'Gone', kind: AccountKind.cash)).name,
          'Gone');
    });

    test('edit: no difference ⇒ the row stays, updated_at included', () async {
      final Account before = stored('a', 'Wallet');
      await accounts.insert(before);
      expect(await edit(id: 'a', name: ' Wallet ', kind: AccountKind.cash),
          before);
      expect(await accounts.byId('a'), before);
    });

    test('edit: unknown, archived or deleted ⇒ AccountNotActiveException',
        () async {
      final Account old = stored('b', 'Old', archivedAt: t0);
      final Account gone = stored('c', 'Gone', deletedAt: t0);
      await accounts.insert(old);
      await accounts.insert(gone);
      for (final String id in <String>['nope', 'b', 'c']) {
        await expectLater(edit(id: id, name: 'New', kind: AccountKind.cash),
            throwsA(isA<AccountNotActiveException>()),
            reason: id);
      }
      expect(await accounts.byId('nope'), isNull);
      expect(await accounts.byId('b'), old);
      expect(await accounts.byId('c'), gone);
    });

    test('archive: leaves the active list, keeps the row and its '
        'transactions (DD-06, DD-08), and is not counted on Home', () async {
      await accounts.insert(
          stored('a', 'Wallet', opening: Money.rial(BigInt.from(1000))));
      await accounts
          .insert(stored('b', 'Bank', opening: Money.rial(BigInt.from(500))));
      final Transaction spent = Transaction(
        id: 'tx-1',
        kind: TransactionKind.expense,
        amount: Money.rial(BigInt.from(300)),
        accountId: 'a',
        occurredOn: '2026-12-20',
        createdAt: t0,
        updatedAt: t0,
      );
      await transactions.insert(spent);

      final Account after = await archive('a');
      expect(after.archivedAt, t1);
      expect(after.updatedAt, t1);
      expect(after.isActive, isFalse);
      expect(after.opening, Money.rial(BigInt.from(1000)));
      expect(await accounts.byId('a'), after);
      expect((await accounts.listActive()).map((Account a) => a.id),
          <String>['b']);
      expect(await transactions.listForAccount('a'), <Transaction>[spent]);
      expect((await GetHomeBalance(accounts, transactions)()).totals,
          <Money>[Money.rial(BigInt.from(500))]);
    });

    test('archive: a second call keeps the first archive time', () async {
      await accounts.insert(stored('a', 'Wallet'));
      final Account first = await archive('a');
      final Account second =
          await ArchiveAccount(accounts, clock: clockAt(t2))('a');
      expect(second, first);
      expect(await accounts.byId('a'), first);
    });

    test('archive: the name is free for a new account afterwards', () async {
      await accounts.insert(stored('a', 'Wallet'));
      await archive('a');
      final Account fresh = await CreateAccount(accounts)(
          name: 'wallet',
          kind: AccountKind.cash,
          opening: Money.rial(BigInt.zero));
      expect(await accounts.listActive(), <Account>[fresh]);
    });

    test('archive: unknown or deleted ⇒ AccountNotActiveException', () async {
      final Account gone = stored('c', 'Gone', deletedAt: t0);
      await accounts.insert(gone);
      for (final String id in <String>['nope', 'c']) {
        await expectLater(
            archive(id), throwsA(isA<AccountNotActiveException>()),
            reason: id);
      }
      expect(await accounts.byId('c'), gone);
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  contract(
      'in memory',
      () async => (
            InMemoryAccountRepository(),
            InMemoryTransactionRepository(),
            () async {},
          ));

  contract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    return (
      SqliteAccountRepository(db),
      SqliteTransactionRepository(db),
      db.close,
    );
  });

  test('SQLite on a file: an edit and an archive survive close and reopen',
      () async {
    final Directory dir = Directory.systemTemp.createTempSync('t090_accounts_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final File path = File('${dir.path}/app.sqlite');
    final AppDatabase first = openAppDatabase(path);
    final SqliteAccountRepository before = SqliteAccountRepository(first);
    await before.insert(stored('a', 'Wallet'));
    await before.insert(stored('b', 'Bank', kind: AccountKind.bank));
    final Account edited = await EditAccount(before, clock: clockAt(t1))(
        id: 'a', name: 'Purse', kind: AccountKind.cash);
    final Account archived =
        await ArchiveAccount(before, clock: clockAt(t2))('b');
    await first.close();

    final AppDatabase second = openAppDatabase(path);
    final SqliteAccountRepository after = SqliteAccountRepository(second);
    expect(await after.listActive(), <Account>[edited]);
    expect(await after.byId('b'), archived);
    await second.close();
  });
}
