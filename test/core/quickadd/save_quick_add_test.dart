// T-086: SaveQuickAdd and UndoQuickAdd on the in-memory and the SQLite store
// (UI spec 6: IDP-01…IDP-06, UN-01, TQ-03 money cases; DATA_MODEL §8; I-04,
// I-05, I-06). Synthetic data only.
// T-093 (ADVISOR_REPLY-019 Decision 2, SE-24): a draft with a category
// archived in the meantime is saved as typed (DD-08).

import 'dart:async';
import 'dart:io';

import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/quickadd/quick_add.dart';
import 'package:bluehesab_mini/core/quickadd/quick_add_store.dart';
import 'package:bluehesab_mini/core/quickadd/sqlite_quick_add_store.dart';
import 'package:bluehesab_mini/core/transactions/account_balance.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import '../persistence/schema_v3_test.dart' show category;
import '../transactions/tx_samples.dart';

final DateTime fixedNow = DateTime.utc(2026, 12, 19, 5, 30);
DateTime clock() => fixedNow;

/// Accounts of every fixture: `a` (IRR, opening 5000), `b` (IRR), `usd`
/// (USD) and `old` (IRR, archived).
final List<Account> seedAccounts = <Account>[
  sampleAccount('a', opening: 5000),
  sampleAccount('b'),
  sampleAccount('usd', currency: Currency.usd),
  Account(
    id: 'old',
    name: 'old',
    nameNorm: 'old',
    kind: AccountKind.cash,
    opening: irr(0),
    createdAt: t0,
    updatedAt: t0,
    archivedAt: t0,
  ),
];

/// One store under test with the account and transaction views of it.
final class Fixture {
  Fixture(this.store, this.accounts, this.transactions, this.close,
      {Future<void> Function(String id)? addArchivedCategory})
      : addArchivedCategory = addArchivedCategory ?? _noCategoryTable;

  final QuickAddStore store;
  final AccountRepository accounts;
  final TransactionRepository transactions;
  final Future<void> Function() close;

  /// Stores an archived expense category [id] where the store has a
  /// `categories` table (SQLite); the memory store keeps no categories.
  final Future<void> Function(String id) addArchivedCategory;

  static Future<void> _noCategoryTable(String id) async {}

  /// Every row that is not deleted, over all seeded accounts.
  Future<Set<String>> liveIds() async => <String>{
        for (final Account a in seedAccounts)
          for (final Transaction t in await transactions.listForAccount(a.id))
            t.id,
      };
}

Future<Fixture> memoryFixture() async {
  final InMemoryAccountRepository accounts = InMemoryAccountRepository();
  for (final Account a in seedAccounts) {
    await accounts.insert(a);
  }
  final InMemoryQuickAddStore store = InMemoryQuickAddStore();
  return Fixture(store, accounts, store.transactions, () async {});
}

Future<Fixture> sqliteFixture() async {
  final AppDatabase db = openInMemoryAppDatabase();
  final SqliteAccountRepository accounts = SqliteAccountRepository(db);
  for (final Account a in seedAccounts) {
    await accounts.insert(a);
  }
  return Fixture(SqliteQuickAddStore(db), accounts,
      SqliteTransactionRepository(db), db.close,
      addArchivedCategory: (String id) =>
          category(db, id, id, archivedAt: '2026-12-18T06:00:00.000Z'));
}

MoneyEntryDraft expense(int rial,
        {String accountId = 'a',
        String? note,
        String date = '2026-12-19',
        Money? amount}) =>
    MoneyEntryDraft(
      kind: TransactionKind.expense,
      amount: amount ?? irr(rial),
      accountId: accountId,
      date: date,
      note: note,
    );

void contract(String name, Future<Fixture> Function() open) {
  group('SaveQuickAdd/UndoQuickAdd: $name', () {
    late Fixture f;
    late SaveQuickAdd save;
    late UndoQuickAdd undo;
    setUp(() async {
      f = await open();
      save = SaveQuickAdd(f.store, f.accounts, clock: clock);
      undo = UndoQuickAdd(f.store, clock: clock);
    });
    tearDown(() => f.close());

    test('TQ-03 a / I-05: one id, one draft ⇒ one record; the replay is '
        'the same record with wasDuplicate', () async {
      final QuickAddResult first =
          await save(expense(1250000), clientRequestId: 'r1');
      expect(first, isA<QuickAddSaved>());
      final QuickAddSaved saved = first as QuickAddSaved;
      expect(saved.wasDuplicate, isFalse);
      expect(await save(expense(1250000), clientRequestId: 'r1'),
          QuickAddSaved(saved.recordId, wasDuplicate: true));
      expect(await f.liveIds(), <String>{saved.recordId});
      final Transaction row = (await f.store.byId(saved.recordId))!;
      expect(row.kind, TransactionKind.expense);
      expect(row.amount, irr(1250000));
      expect(row.accountId, 'a');
      expect(row.occurredOn, '2026-12-19');
      expect(row.origin, TransactionOrigin.manual);
      expect(row.createdAt, '2026-12-19T05:30:00.000Z');
    });

    test('TQ-03 b / IDP-01: same id, other amount ⇒ idempotencyConflict; '
        'the first record is unchanged', () async {
      final QuickAddSaved saved =
          await save(expense(1000), clientRequestId: 'r1') as QuickAddSaved;
      expect(await save(expense(2000), clientRequestId: 'r1'),
          const QuickAddFailed(QuickAddFailure.idempotencyConflict));
      expect((await f.store.byId(saved.recordId))!.amount, irr(1000));
      expect(await f.liveIds(), <String>{saved.recordId});
    });

    test('TQ-03 c / IDP-06: invalid drafts ⇒ unknown and nothing stored',
        () async {
      final Map<String, QuickAddDraft> bad = <String, QuickAddDraft>{
        'zero': expense(0),
        'negative': expense(-5),
        'transfer to itself': TransferDraft(
            amount: irr(10), fromAccountId: 'a', toAccountId: 'a',
            date: '2026-12-19'),
        'transfer IRR to USD': TransferDraft(
            amount: irr(10), fromAccountId: 'a', toAccountId: 'usd',
            date: '2026-12-19'),
        'USD amount on an IRR account':
            expense(0, amount: Money(BigInt.from(100), Currency.usd)),
        'note of 201 characters': expense(10, note: ' ${'n' * 201} '),
        'entry with kind transfer': MoneyEntryDraft(
            kind: TransactionKind.transfer, amount: irr(10), accountId: 'a',
            date: '2026-12-19'),
        'not a date': expense(10, date: '2026-02-30'),
      };
      int i = 0;
      for (final MapEntry<String, QuickAddDraft> e in bad.entries) {
        expect(await save(e.value, clientRequestId: 'bad-${i++}'),
            const QuickAddFailed(QuickAddFailure.unknown),
            reason: e.key);
      }
      expect(await save(expense(10), clientRequestId: ''),
          const QuickAddFailed(QuickAddFailure.unknown));
      expect(await f.liveIds(), isEmpty);
      // AM-01: an amount above the cap cannot even be built.
      expect(() => Money.rial(BigInt.from(10).pow(18)), throwsArgumentError);
    });

    test('a note of exactly 200 characters after trimming is saved; a blank '
        'note is none (NT-01)', () async {
      final QuickAddSaved a = await save(
              expense(10, note: '  ${'n' * 200}\n'), clientRequestId: 'n1')
          as QuickAddSaved;
      final Transaction ta = (await f.store.byId(a.recordId))!;
      expect(ta.note, 'n' * 200);
      expect(ta.noteNorm, isNotNull);
      final QuickAddSaved b =
          await save(expense(10, note: '   '), clientRequestId: 'n2')
              as QuickAddSaved;
      final Transaction tb = (await f.store.byId(b.recordId))!;
      expect(tb.note, isNull);
      expect(tb.noteNorm, isNull);
    });

    test('SD-05: unknown or archived account ⇒ accountMissing, nothing '
        'stored', () async {
      expect(await save(expense(10, accountId: 'nope'), clientRequestId: 'm1'),
          const QuickAddFailed(QuickAddFailure.accountMissing));
      expect(await save(expense(10, accountId: 'old'), clientRequestId: 'm2'),
          const QuickAddFailed(QuickAddFailure.accountMissing));
      expect(
          await save(
              TransferDraft(
                  amount: irr(10),
                  fromAccountId: 'a',
                  toAccountId: 'nope',
                  date: '2026-12-19'),
              clientRequestId: 'm3'),
          const QuickAddFailed(QuickAddFailure.accountMissing));
      expect(await f.liveIds(), isEmpty);
    });

    test('SE-24 c: a category archived meanwhile ⇒ saved as typed; the row '
        'keeps category_id (DD-08)', () async {
      await f.addArchivedCategory('old-food');
      final QuickAddResult result = await save(
          MoneyEntryDraft(
            kind: TransactionKind.expense,
            amount: irr(1000),
            accountId: 'a',
            date: '2026-12-19',
            categoryId: 'old-food',
          ),
          clientRequestId: 'r-archived');
      expect(result, isA<QuickAddSaved>());
      final Transaction row =
          (await f.store.byId((result as QuickAddSaved).recordId))!;
      expect(row.categoryId, 'old-food');
      expect(row.amount, irr(1000));
    });

    test('a transfer moves money between two accounts (I-03)', () async {
      final QuickAddSaved s = await save(
          TransferDraft(
              amount: irr(700),
              fromAccountId: 'a',
              toAccountId: 'b',
              date: '2026-12-19',
              note: 'move'),
          clientRequestId: 't1') as QuickAddSaved;
      final Transaction t = (await f.store.byId(s.recordId))!;
      expect(t.kind, TransactionKind.transfer);
      expect(t.toAccountId, 'b');
      expect(t.categoryId, isNull);
      expect(accountBalance(seedAccounts[0], await f.transactions.listForAccount('a')),
          irr(4300));
      expect(accountBalance(seedAccounts[1], await f.transactions.listForAccount('b')),
          irr(700));
    });

    test('UN-01 / §8: undo removes the record; a second undo changes nothing; '
        'a replay after undo is a duplicate and creates nothing', () async {
      final QuickAddSaved s =
          await save(expense(1000), clientRequestId: 'u1') as QuickAddSaved;
      expect(accountBalance(seedAccounts[0], await f.transactions.listForAccount('a')),
          irr(4000));
      expect(await undo(s.recordId), isTrue);
      expect(await f.liveIds(), isEmpty);
      expect(accountBalance(seedAccounts[0], await f.transactions.listForAccount('a')),
          irr(5000));
      final String deletedAt = (await f.store.byId(s.recordId))!.deletedAt!;
      expect(await undo(s.recordId), isTrue);
      expect((await f.store.byId(s.recordId))!.deletedAt, deletedAt);
      expect(await save(expense(1000), clientRequestId: 'u1'),
          QuickAddSaved(s.recordId, wasDuplicate: true));
      expect(await f.liveIds(), isEmpty);
      expect(await undo('no-such-record'), isFalse);
    });

    test('IDP-01: a retry after the account was archived still returns the '
        'saved record', () async {
      // Covered through the store: the replay is answered before the
      // account check, so an account missing from the active list does not
      // turn a saved record into accountMissing.
      final QuickAddSaved s =
          await save(expense(10), clientRequestId: 'k1') as QuickAddSaved;
      final SaveQuickAdd noAccounts =
          SaveQuickAdd(f.store, InMemoryAccountRepository(), clock: clock);
      expect(await noAccounts(expense(10), clientRequestId: 'k1'),
          QuickAddSaved(s.recordId, wasDuplicate: true));
    });

    test('IDP-02: past the save-timeout ⇒ unknown and nothing stored',
        () async {
      final _SlowStore slow = _SlowStore(f.store);
      final SaveQuickAdd slowSave = SaveQuickAdd(slow, f.accounts,
          clock: clock, timeout: const Duration(milliseconds: 20));
      expect(await slowSave(expense(10), clientRequestId: 's1'),
          const QuickAddFailed(QuickAddFailure.unknown));
      expect(await f.liveIds(), isEmpty);
      slow.release.complete();
    });

    test('TQ-03 d: a full store ⇒ storageFull and nothing stored', () async {
      final SaveQuickAdd full =
          SaveQuickAdd(_FullStore(f.store), f.accounts, clock: clock);
      expect(await full(expense(10), clientRequestId: 'f1'),
          const QuickAddFailed(QuickAddFailure.storageFull));
      expect(await f.liveIds(), isEmpty);
    });

    test('UN-01: a failing undo answers false and the record stays',
        () async {
      final QuickAddSaved s =
          await save(expense(10), clientRequestId: 'e1') as QuickAddSaved;
      expect(await UndoQuickAdd(_BrokenDelete(f.store), clock: clock)(s.recordId),
          isFalse);
      expect(await f.liveIds(), <String>{s.recordId});
    });
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  contract('memory', memoryFixture);
  contract('SQLite', sqliteFixture);

  group('SQLite only', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('t086_quickadd_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('I-05: the replay is a duplicate across a restart from the same file',
        () async {
      final File file = File('${dir.path}/app.sqlite');
      final AppDatabase first = openAppDatabase(file);
      final SqliteAccountRepository accounts = SqliteAccountRepository(first);
      for (final Account a in seedAccounts) {
        await accounts.insert(a);
      }
      final QuickAddSaved s = await SaveQuickAdd(
              SqliteQuickAddStore(first), accounts, clock: clock)(expense(10),
          clientRequestId: 'p1') as QuickAddSaved;
      await first.close();

      final AppDatabase second = openAppDatabase(file);
      expect(
          await SaveQuickAdd(SqliteQuickAddStore(second),
              SqliteAccountRepository(second), clock: clock)(expense(10),
              clientRequestId: 'p1'),
          QuickAddSaved(s.recordId, wasDuplicate: true));
      expect(await count(second, 'transactions'), 1);
      expect(await count(second, 'idempotency'), 1);
      await second.close();
    });

    test('§8 atomicity and real SQLITE_FULL: the transaction row is rolled '
        'back when the idempotency row does not fit', () async {
      final AppDatabase db = openInMemoryAppDatabase();
      final SqliteAccountRepository accounts = SqliteAccountRepository(db);
      for (final Account a in seedAccounts) {
        await accounts.insert(a);
      }
      // No page may be added; fill the idempotency page with rows of the
      // same size as the coming one, keyed below it, until one fails.
      final QueryRow pages =
          await db.customSelect('PRAGMA page_count').getSingle();
      await db.customStatement(
          'PRAGMA max_page_count = ${pages.read<int>('page_count')}');
      bool full = false;
      for (int i = 0; i < 2000 && !full; i++) {
        try {
          await db.customStatement(
            'INSERT INTO idempotency (client_request_id, record_kind, '
            'record_id, created_at) VALUES (?, ?, ?, ?)',
            <Object?>[
              'r${i.toString().padLeft(35, '0')}',
              'transaction',
              'x' * 36,
              '2026-12-19T05:30:00.000Z',
            ],
          );
        } on Object catch (e) {
          expect(e.toString(), contains('database or disk is full'));
          full = true;
        }
      }
      expect(full, isTrue);
      final int before = await count(db, 'idempotency');

      expect(
          await SaveQuickAdd(SqliteQuickAddStore(db), accounts, clock: clock)(
              expense(10),
              clientRequestId: 'z${'9' * 35}'),
          const QuickAddFailed(QuickAddFailure.storageFull));
      expect(await count(db, 'transactions'), 0);
      expect(await count(db, 'idempotency'), before);
      await db.close();
    });
  });
}

Future<int> count(AppDatabase db, String table) async {
  final QueryRow r =
      await db.customSelect('SELECT count(*) AS n FROM $table').getSingle();
  return r.read<int>('n');
}

/// A store whose insert waits until [release] completes (IDP-02).
final class _SlowStore implements QuickAddStore {
  _SlowStore(this._inner);

  final QuickAddStore _inner;
  final Completer<void> release = Completer<void>();

  @override
  Future<Transaction?> recordFor(String clientRequestId) =>
      _inner.recordFor(clientRequestId);

  @override
  Future<Transaction?> insertOnce(
      String clientRequestId, Transaction record, String at) async {
    await release.future;
    return null; // never writes: the timed-out attempt stored nothing
  }

  @override
  Future<Transaction?> byId(String id) => _inner.byId(id);

  @override
  Future<void> softDelete(String id, String at) => _inner.softDelete(id, at);
}

/// A store that is full (TQ-03 d, injected).
final class _FullStore implements QuickAddStore {
  _FullStore(this._inner);

  final QuickAddStore _inner;

  @override
  Future<Transaction?> recordFor(String clientRequestId) =>
      _inner.recordFor(clientRequestId);

  @override
  Future<Transaction?> insertOnce(
          String clientRequestId, Transaction record, String at) async =>
      throw const StorageFullException();

  @override
  Future<Transaction?> byId(String id) => _inner.byId(id);

  @override
  Future<void> softDelete(String id, String at) => _inner.softDelete(id, at);
}

/// A store whose soft delete fails (TQ-06 c).
final class _BrokenDelete implements QuickAddStore {
  _BrokenDelete(this._inner);

  final QuickAddStore _inner;

  @override
  Future<Transaction?> recordFor(String clientRequestId) =>
      _inner.recordFor(clientRequestId);

  @override
  Future<Transaction?> insertOnce(
          String clientRequestId, Transaction record, String at) =>
      _inner.insertOnce(clientRequestId, record, at);

  @override
  Future<Transaction?> byId(String id) => _inner.byId(id);

  @override
  Future<void> softDelete(String id, String at) async =>
      throw StateError('synthetic failure');
}
