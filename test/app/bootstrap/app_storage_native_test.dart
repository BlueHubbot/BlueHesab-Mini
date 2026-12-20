// T-075: native app storage (ADR-0003; MG-01, MG-03). The directory is
// injected (a temp folder) because `path_provider` has no platform channel
// in `flutter test`. Synthetic data only.
// T-083: the accounts port shares the one connection (ADR-0003, CM-01).
// T-089: so does the transactions port (GetHomeBalance reads both).
// T-084: MG-02 recovery copy before a migration.

import 'dart:io';

import 'package:bluehesab_mini/app/bootstrap/app_storage_base.dart';
import 'package:bluehesab_mini/app/bootstrap/app_storage_native.dart';
import 'package:bluehesab_mini/core/accounts/account.dart';
import 'package:bluehesab_mini/core/accounts/account_repository.dart';
import 'package:bluehesab_mini/core/accounts/account_use_cases.dart';
import 'package:bluehesab_mini/core/accounts/sqlite_account_repository.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/persistence/recovery_copy.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';
import 'package:bluehesab_mini/core/settings/theme_setting_types.dart';
import 'package:bluehesab_mini/core/transactions/sqlite_transaction_repository.dart';
import 'package:bluehesab_mini/core/transactions/transaction.dart';
import 'package:bluehesab_mini/core/transactions/transaction_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t075_storage_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File dbFile(Directory d) =>
      File('${d.path}${Platform.pathSeparator}$appDatabaseFileName');

  test('creates the database in the given directory (made if missing) and '
      'keeps a theme across close and reopen', () async {
    final Directory nested =
        Directory('${dir.path}${Platform.pathSeparator}support');
    expect(nested.existsSync(), isFalse);

    final AppStorage first = await openNativeAppStorage(() async => nested);
    expect(first.persistent, isTrue);
    expect(first.openError, isNull);
    expect(dbFile(nested).existsSync(), isTrue);
    await Settings(first.settings).write(SettingsKeys.theme, ThemeChoice.glow);
    await first.close();

    final AppStorage second = await openNativeAppStorage(() async => nested);
    expect(second.persistent, isTrue);
    expect(await Settings(second.settings).read(SettingsKeys.theme),
        ThemeChoice.glow);
    await second.close();
  });

  test('MG-03: a file newer than the build falls back to memory, keeps the '
      'error and leaves the file unchanged', () async {
    final AppDatabase db = openAppDatabase(dbFile(dir));
    await db.customStatement(
        'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)',
        <Object?>['ui.theme', '"plum"', '2026-12-13T06:00:00.000Z']);
    await db.customStatement(
        'PRAGMA user_version = ${appMigrations.length + 1}');
    await db.close();
    final List<int> bytes = dbFile(dir).readAsBytesSync();

    final AppStorage storage = await openNativeAppStorage(() async => dir);
    expect(storage.persistent, isFalse);
    expect(storage.openError, isA<SchemaTooNewException>());
    // The fallback store is empty: the default theme, not the file's row.
    expect(await Settings(storage.settings).read(SettingsKeys.theme),
        ThemeChoice.ivory);
    await storage.close();
    expect(dbFile(dir).readAsBytesSync(), bytes);
  });

  test('a failing directory provider falls back to memory', () async {
    final AppStorage storage = await openNativeAppStorage(
        () async => throw const FileSystemException('no support directory'));
    expect(storage.persistent, isFalse);
    expect(storage.openError, isA<FileSystemException>());
    await Settings(storage.settings).write(SettingsKeys.theme, ThemeChoice.clay);
    expect(await Settings(storage.settings).read(SettingsKeys.theme),
        ThemeChoice.clay);
  });

  test('negative control: a healthy file is used, not the fallback', () async {
    final AppDatabase db = openAppDatabase(dbFile(dir));
    await db.userVersion();
    await db.close();
    final AppStorage storage = await openNativeAppStorage(() async => dir);
    expect(storage.persistent, isTrue);
    expect(storage.openError, isNull);
    await storage.close();
  });

  test('T-083: accounts live in the same file and survive close and reopen',
      () async {
    final AppStorage first = await openNativeAppStorage(() async => dir);
    expect(first.accounts, isA<SqliteAccountRepository>());
    expect(await ListActiveAccounts(first.accounts)(), isEmpty);
    final Account made = await CreateAccount(first.accounts)(
        name: 'Wallet',
        kind: AccountKind.cash,
        opening: Money(BigInt.zero, Currency.irr));
    await first.close();

    final AppStorage second = await openNativeAppStorage(() async => dir);
    expect(await ListActiveAccounts(second.accounts)(), <Account>[made]);
    await second.close();
  });

  test('T-083: the memory fallback has an empty in-memory account store',
      () async {
    final AppStorage storage = await openNativeAppStorage(
        () async => throw const FileSystemException('no support directory'));
    expect(storage.accounts, isA<InMemoryAccountRepository>());
    expect(await ListActiveAccounts(storage.accounts)(), isEmpty);
  });

  test('T-089: transactions live in the same file and survive close and '
      'reopen; GetHomeBalance reads them', () async {
    final AppStorage first = await openNativeAppStorage(() async => dir);
    expect(first.transactions, isA<SqliteTransactionRepository>());
    final Account made = await CreateAccount(first.accounts)(
        name: 'Wallet',
        kind: AccountKind.cash,
        opening: Money.rial(BigInt.from(1250000)));
    await first.transactions.insert(Transaction(
      id: 'tx-1',
      kind: TransactionKind.expense,
      amount: Money.rial(BigInt.from(250000)),
      accountId: made.id,
      occurredOn: '2026-12-10',
      createdAt: '2026-12-10T08:00:00.000Z',
      updatedAt: '2026-12-10T08:00:00.000Z',
    ));
    await first.close();

    final AppStorage second = await openNativeAppStorage(() async => dir);
    expect((await second.transactions.listForAccount(made.id)).single.id,
        'tx-1');
    final HomeBalance b =
        await GetHomeBalance(second.accounts, second.transactions)();
    expect(b.totals, <Money>[Money.rial(BigInt.from(1000000))]);
    await second.close();
  });

  test('T-089: the memory fallback has an empty in-memory transaction store',
      () async {
    final AppStorage storage = await openNativeAppStorage(
        () async => throw const FileSystemException('no support directory'));
    expect(storage.transactions, isA<InMemoryTransactionRepository>());
  });

  group('T-084 MG-02', () {
    DateTime fixedNow() => DateTime.utc(2026, 12, 18, 5, 9, 0, 1);
    const String stamp = '20261218T050900001Z';

    List<String> recoveryNames() => dir
        .listSync()
        .map((FileSystemEntity e) =>
            e.uri.pathSegments.lastWhere((String s) => s.isNotEmpty))
        .where((String n) => n.contains('.recovery-'))
        .toList()
      ..sort();

    Future<List<int>> writeV1() async {
      final AppDatabase v1 =
          openAppDatabase(dbFile(dir), migrations: appMigrations.sublist(0, 1));
      await v1.customStatement(
          'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)',
          <Object?>['ui.theme', '"plum"', '2026-12-18T05:00:00.000Z']);
      await v1.close();
      return dbFile(dir).readAsBytesSync();
    }

    test('a v1 file is copied, then migrated to the build version; the '
        'copy equals the pre-open bytes', () async {
      final List<int> before = await writeV1();
      final AppStorage storage =
          await openNativeAppStorage(() async => dir, now: fixedNow);
      expect(storage.persistent, isTrue);
      expect(storage.openError, isNull);
      expect(await Settings(storage.settings).read(SettingsKeys.theme),
          ThemeChoice.plum);
      await storage.close();
      expect(sqliteHeaderUserVersion(dbFile(dir)), appMigrations.length);
      expect(recoveryNames(), <String>['$appDatabaseFileName.recovery-v1-$stamp']);
      expect(
          File('${dbFile(dir).path}.recovery-v1-$stamp').readAsBytesSync(),
          before);
    });

    test('fresh install and a v2 reopen make no copy', () async {
      final AppStorage first =
          await openNativeAppStorage(() async => dir, now: fixedNow);
      await first.close();
      final AppStorage second =
          await openNativeAppStorage(() async => dir, now: fixedNow);
      expect(second.persistent, isTrue);
      await second.close();
      expect(recoveryNames(), isEmpty);
    });

    test('a copy that cannot be written stops the open: memory fallback, '
        'file still v1 byte for byte', () async {
      final List<int> before = await writeV1();
      Directory('${dbFile(dir).path}.recovery-v1-$stamp').createSync();
      final AppStorage storage =
          await openNativeAppStorage(() async => dir, now: fixedNow);
      expect(storage.persistent, isFalse);
      expect(storage.openError, isA<RecoveryCopyException>());
      await storage.close();
      expect(dbFile(dir).readAsBytesSync(), before);
      expect(sqliteHeaderUserVersion(dbFile(dir)), 1);
    });
  });
}
