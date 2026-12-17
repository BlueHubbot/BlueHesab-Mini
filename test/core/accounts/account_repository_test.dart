// T-082: accounts (DATA_MODEL §5, DD-02, I-01; SD-05, QX-21). One suite
// runs on the in-memory and the SQLite repository; restart from the same
// file on SQLite. Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/account_use_cases.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/ids/uuid_v7.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

final Money zeroIrr = Money.rial(BigInt.zero);

/// A clock that moves 1 ms per call, from 2026-12-17 05:00 UTC.
DateTime Function() steppingClock() {
  int ms = DateTime.utc(2026, 12, 17, 5).millisecondsSinceEpoch;
  return () => DateTime.fromMillisecondsSinceEpoch(ms++, isUtc: true);
}

Account stored(String id, String norm, {String? archivedAt, String? deletedAt,
        String createdAt = '2026-12-17T04:00:00.000Z'}) =>
    Account(
      id: id,
      name: norm,
      nameNorm: norm,
      kind: AccountKind.bank,
      opening: zeroIrr,
      createdAt: createdAt,
      updatedAt: createdAt,
      archivedAt: archivedAt,
      deletedAt: deletedAt,
    );

void repositoryContract(
  String name,
  Future<(AccountRepository, Future<void> Function())> Function() open,
) {
  group('AccountRepository: $name', () {
    late AccountRepository repo;
    late Future<void> Function() close;
    late CreateAccount create;
    late ListActiveAccounts list;
    setUp(() async {
      (repo, close) = await open();
      final DateTime Function() clock = steppingClock();
      create = CreateAccount(repo, clock: clock, ids: UuidV7(clock: clock));
      list = ListActiveAccounts(repo);
    });
    tearDown(() => close());

    test('empty at first (no default account, DATA_MODEL §7)', () async {
      expect(await list(), isEmpty);
    });

    test('CreateAccount stores a trimmed name, its norm, kind, zero opening, '
        'UUIDv7 id and ms timestamps', () async {
      final Account a = await create(
          name: '  Wallet  ', kind: AccountKind.cash, opening: zeroIrr);
      expect(a.name, 'Wallet');
      expect(a.nameNorm, 'wallet');
      expect(a.kind, AccountKind.cash);
      expect(a.currency, Currency.irr);
      expect(a.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(a.createdAt, '2026-12-17T05:00:00.000Z');
      expect(a.updatedAt, a.createdAt);
      expect(a.isActive, isTrue);
      expect(await list(), <Account>[a]);
    });

    test('SD-05: a blank name is refused and nothing is stored', () async {
      for (final String blank in <String>['', '   ', '\u200C', '\t\n']) {
        await expectLater(
            create(name: blank, kind: AccountKind.cash, opening: zeroIrr),
            throwsA(isA<BlankAccountNameException>()),
            reason: 'name "$blank"');
      }
      expect(await list(), isEmpty);
    });

    test('SD-05/QX-21: same normalizeForSearch as an active account is a '
        'duplicate (Arabic kaf/yeh, digits, spaces, case); nothing stored',
        () async {
      // Persian keheh U+06A9 and yeh U+06CC, Persian digit one U+06F1.
      final Account first = await create(
          name: '\u06A9\u06CC\u0641 \u06F1',
          kind: AccountKind.cash,
          opening: zeroIrr);
      // Arabic kaf U+0643, Arabic yeh U+064A, Latin 1, extra spaces.
      await expectLater(
          create(
              name: '  \u0643\u064A\u0641   1 ',
              kind: AccountKind.bank,
              opening: zeroIrr),
          throwsA(isA<DuplicateAccountNameException>()));
      await create(name: 'Bank', kind: AccountKind.bank, opening: zeroIrr);
      await expectLater(
          create(name: ' BANK ', kind: AccountKind.bank, opening: zeroIrr),
          throwsA(isA<DuplicateAccountNameException>()));
      final List<Account> active = await list();
      expect(active, hasLength(2));
      expect(active.first, first);
    });

    test('SD-05: archived or deleted accounts do not block the name and are '
        'not listed', () async {
      await repo.insert(stored('a1', 'wallet',
          archivedAt: '2026-12-17T04:30:00.000Z'));
      await repo.insert(
          stored('a2', 'wallet', deletedAt: '2026-12-17T04:40:00.000Z'));
      expect(await list(), isEmpty);
      final Account a = await create(
          name: 'Wallet', kind: AccountKind.cash, opening: zeroIrr);
      expect(await list(), <Account>[a]);
    });

    test('I-01/DD-02: 18-digit opening balances round-trip exactly, in the '
        'account currency', () async {
      final BigInt max = Money.maxAbsMinor;
      final Account big = await create(
          name: 'Big',
          kind: AccountKind.bank,
          opening: Money(max, Currency.usd));
      final Account neg = await create(
          name: 'Overdraft', kind: AccountKind.bank, opening: Money.rial(-max));
      final List<Account> active = await list();
      expect(active, <Account>[big, neg]);
      expect(active[0].opening.minor, max);
      expect(active[0].currency, Currency.usd);
      expect(active[1].opening.minor, -max);
      expect(active[1].currency, Currency.irr);
    });

    test('registration order: sort_order, created_at, id', () async {
      await repo.insert(stored('b', 'b', createdAt: '2026-12-17T04:00:00.000Z'));
      await repo.insert(stored('a', 'a', createdAt: '2026-12-17T04:00:00.000Z'));
      await repo.insert(stored('c', 'c', createdAt: '2026-12-17T03:00:00.000Z'));
      expect((await list()).map((Account x) => x.id), <String>['c', 'a', 'b']);
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  repositoryContract('in memory', () async {
    return (InMemoryAccountRepository(), () async {});
  });

  repositoryContract('SQLite', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    return (SqliteAccountRepository(db), db.close);
  });

  group('SQLite on a file', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('t082_accounts_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('restart: accounts survive close and reopen; money stored as '
        'canonical decimal TEXT (DD-02)', () async {
      final File path = File('${dir.path}/app.sqlite');
      final AppDatabase first = openAppDatabase(path);
      final DateTime Function() clock = steppingClock();
      final CreateAccount create =
          CreateAccount(SqliteAccountRepository(first), clock: clock);
      final Account a = await create(
          name: 'Cash',
          kind: AccountKind.cash,
          opening: Money.rial(BigInt.from(-1250000)));
      final QueryRow raw = await first
          .customSelect('SELECT typeof(opening_balance_minor) AS t, '
              'opening_balance_minor AS v, currency FROM accounts')
          .getSingle();
      expect(raw.read<String>('t'), 'text');
      expect(raw.read<String>('v'), '-1250000');
      expect(raw.read<String>('currency'), 'IRR');
      await first.close();

      final AppDatabase second = openAppDatabase(path);
      expect(await ListActiveAccounts(SqliteAccountRepository(second))(),
          <Account>[a]);
      await second.close();
    });
  });
}
