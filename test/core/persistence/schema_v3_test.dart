// T-085: schema step v3 (DATA_MODEL §5 `categories`, `transactions`; §9
// MG-01, MG-04; DD-02 CHECK). Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

/// Type, name and SQL of every schema object, sorted.
Future<List<String>> masterSchema(AppDatabase db) async {
  final List<QueryRow> rows = await db
      .customSelect('SELECT type, name, sql FROM sqlite_master '
          "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name")
      .get();
  return <String>[
    for (final QueryRow r in rows)
      '${r.read<String>('type')} ${r.read<String>('name')}: '
          '${r.readNullable<String>('sql')}',
  ];
}

const String t0 = '2026-12-18T05:00:00.000Z';

Future<void> account(AppDatabase db, String id,
        {String currency = 'IRR'}) =>
    db.customStatement(
      'INSERT INTO accounts (id, name, name_norm, kind, currency, '
      'created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      <Object?>[id, id, id, 'bank', currency, t0, t0],
    );

Future<void> category(AppDatabase db, String id, String norm,
        {String kind = 'expense', String? archivedAt}) =>
    db.customStatement(
      'INSERT INTO categories (id, kind, name, name_norm, icon_id, '
      'created_at, updated_at, archived_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>[id, kind, norm, norm, 'icon-x', t0, t0, archivedAt],
    );

/// Steps v1..v3 only (T-086 added v4).
final List<Migration> v3Steps = appMigrations.sublist(0, 3);

int _n = 0;

Future<void> tx(
  AppDatabase db, {
  String kind = 'expense',
  String amount = '1000',
  String currency = 'IRR',
  String accountId = 'a',
  String? toAccountId,
  String? categoryId,
  String origin = 'manual',
}) =>
    db.customStatement(
      'INSERT INTO transactions (id, kind, amount_minor, currency, '
      'account_id, to_account_id, category_id, occurred_on, origin, '
      'created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>[
        'tx-${_n++}',
        kind,
        amount,
        currency,
        accountId,
        toAccountId,
        categoryId,
        '2026-12-18',
        origin,
        t0,
        t0,
      ],
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t085_schema_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('MG-01: v1 and v2 are unchanged; v3 follows them', () {
    // T-086: pinned to steps 1..3 now that the build has later steps.
    expect(v3Steps.map((Migration m) => m.version), <int>[1, 2, 3]);
    expect(<String>[appMigrations[0].checksum, appMigrations[1].checksum],
        releasedChecksums);
  });

  test('MG-04: a v2 file with an account upgrades to the same schema as a '
      'fresh v3; the account survives', () async {
    final File path = File('${dir.path}/app.sqlite');
    final AppDatabase v2 =
        openAppDatabase(path, migrations: appMigrations.sublist(0, 2));
    expect(await v2.userVersion(), 2);
    await account(v2, 'a');
    await v2.close();

    final AppDatabase upgraded = openAppDatabase(path, migrations: v3Steps);
    expect(await upgraded.userVersion(), 3);
    final AppDatabase fresh = openInMemoryAppDatabase(migrations: v3Steps);
    expect(await fresh.userVersion(), 3);
    expect(await masterSchema(upgraded), await masterSchema(fresh));
    final List<String> schema = await masterSchema(upgraded);
    for (final String name in <String>[
      'table categories:',
      'table transactions:',
      'index ux_categories_active:',
      'index ix_tx_date:',
      'index ix_tx_account_date:',
      'index ix_tx_category_date:',
      'index ix_tx_external_ref:',
    ]) {
      expect(schema, contains(startsWith(name)), reason: name);
    }
    final QueryRow n = await upgraded
        .customSelect("SELECT count(*) AS n FROM accounts WHERE id = 'a'")
        .getSingle();
    expect(n.read<int>('n'), 1);
    await upgraded.close();
    await fresh.close();
  });

  test('§7: categories are not seeded by the migration', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    final QueryRow n = await db
        .customSelect('SELECT count(*) AS n FROM categories')
        .getSingle();
    expect(n.read<int>('n'), 0);
    await db.close();
  });

  test('ux_categories_active: one active (kind, name_norm); archived or '
      'other kind is free', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await category(db, 'c1', 'food');
    await expectLater(category(db, 'c2', 'food'), throwsA(isA<Exception>()));
    await category(db, 'c3', 'food', kind: 'income');
    await db.customStatement(
        "UPDATE categories SET archived_at = '$t0' WHERE id = 'c1'");
    await category(db, 'c4', 'food');
    await expectLater(
        category(db, 'c5', 'x', kind: 'transfer'), throwsA(isA<Exception>()));
    await db.close();
  });

  test('DD-02: canonical positive amounts accepted, others refused', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await account(db, 'a');
    for (final String ok in <String>['1', '1000', '9' * 18]) {
      await tx(db, amount: ok);
    }
    for (final String bad in <String>[
      '0',
      '-1',
      '007',
      '+5',
      '',
      '1.5',
      '1e3',
      ' 1',
      '1${'0' * 18}',
    ]) {
      await expectLater(tx(db, amount: bad), throwsA(isA<Exception>()),
          reason: 'amount "$bad"');
    }
    await db.close();
  });

  test('§5 CHECKs: transfer shape, category, same account, kind, origin',
      () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await account(db, 'a');
    await account(db, 'b');
    await category(db, 'c', 'food');
    await tx(db, kind: 'transfer', toAccountId: 'b');
    await tx(db, categoryId: 'c');
    await tx(db, kind: 'income');
    await tx(db, origin: 'sms');
    final List<Future<void> Function()> bad = <Future<void> Function()>[
      () => tx(db, kind: 'transfer'),
      () => tx(db, toAccountId: 'b'),
      () => tx(db, kind: 'transfer', toAccountId: 'b', categoryId: 'c'),
      () => tx(db, kind: 'transfer', toAccountId: 'a'),
      () => tx(db, kind: 'refund'),
      () => tx(db, origin: 'web'),
    ];
    for (int i = 0; i < bad.length; i++) {
      await expectLater(bad[i](), throwsA(isA<Exception>()), reason: 'case $i');
    }
    await db.close();
  });

  test('foreign keys: unknown account, destination, category or currency '
      'are refused', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await account(db, 'a');
    await account(db, 'b');
    for (final Future<void> Function() f in <Future<void> Function()>[
      () => tx(db, accountId: 'nope'),
      () => tx(db, kind: 'transfer', toAccountId: 'nope'),
      () => tx(db, categoryId: 'nope'),
      () => tx(db, currency: 'XXX'),
    ]) {
      await expectLater(f(), throwsA(isA<Exception>()));
    }
    await db.close();
  });
}

/// v1 and v2 checksums as released (main `2d3ad16`, before T-085;
/// computed independently from that file's statements).
const List<String> releasedChecksums = <String>[
  '9b965bece467def0d726489a153fe825f5a87c2f539febc6afc9da0dbdec8e68',
  'f13869f2a8e1debd49f126842b9c89fd63290d2cda0c7463a696276c9a2f0fb7',
];
