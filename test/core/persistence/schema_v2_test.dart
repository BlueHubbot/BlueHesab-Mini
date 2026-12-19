// T-082: schema step v2 (DATA_MODEL §5 `currencies`, `accounts`; §7 seeds;
// §9 MG-01, MG-04; DD-02 CHECK). Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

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

Future<void> insertRaw(AppDatabase db, String id, String norm,
        {String currency = 'IRR', String opening = '0'}) =>
    db.customStatement(
      'INSERT INTO accounts (id, name, name_norm, kind, currency, '
      'opening_balance_minor, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>[
        id,
        norm,
        norm,
        'cash',
        currency,
        opening,
        '2026-12-17T05:00:00.000Z',
        '2026-12-17T05:00:00.000Z',
      ],
    );

/// Steps v1 and v2 only (T-085 added v3).
final List<Migration> v2Steps = appMigrations.sublist(0, 2);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t082_schema_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the build starts with steps v1 and v2', () {
    expect(appMigrations.take(2).map((m) => m.version), <int>[1, 2]);
  });

  test('MG-04: v1 file upgraded to v2 has the same schema as a fresh v2; '
      'a v1 settings row survives', () async {
    final File path = File('${dir.path}/app.sqlite');
    final AppDatabase v1 =
        openAppDatabase(path, migrations: appMigrations.sublist(0, 1));
    expect(await v1.userVersion(), 1);
    await v1.customStatement(
        'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)',
        <Object?>['ui.theme', '"plum"', '2026-12-17T05:00:00.000Z']);
    await v1.close();

    // T-085: pinned to v2 now that the build has later steps.
    final AppDatabase upgraded = openAppDatabase(path, migrations: v2Steps);
    expect(await upgraded.userVersion(), 2);
    final AppDatabase fresh = openInMemoryAppDatabase(migrations: v2Steps);
    expect(await fresh.userVersion(), 2);
    expect(await masterSchema(upgraded), await masterSchema(fresh));
    expect(await masterSchema(upgraded),
        contains(startsWith('index ux_accounts_active_name:')));
    final QueryRow theme = await upgraded
        .customSelect("SELECT value FROM settings WHERE key = 'ui.theme'")
        .getSingle();
    expect(theme.read<String>('value'), '"plum"');
    final List<QueryRow> history = await upgraded
        .customSelect('SELECT version FROM schema_migrations ORDER BY version')
        .get();
    expect(history.map((QueryRow r) => r.read<int>('version')), <int>[1, 2]);
    await upgraded.close();
    await fresh.close();
  });

  test('§7: currencies = the six seeds = the Currency enum (DD-01)', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    final List<QueryRow> rows = await db
        .customSelect('SELECT code, minor_digits FROM currencies ORDER BY code')
        .get();
    final Map<String, int> stored = <String, int>{
      for (final QueryRow r in rows)
        r.read<String>('code'): r.read<int>('minor_digits'),
    };
    expect(stored, <String, int>{
      for (final Currency c in Currency.values) c.code: c.minorDigits,
    });
    expect(stored.keys.toSet(),
        <String>{'IRR', 'USD', 'EUR', 'GBP', 'AED', 'TRY'});
    await db.close();
  });

  test('§7: no account is seeded', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    final QueryRow n =
        await db.customSelect('SELECT count(*) AS n FROM accounts').getSingle();
    expect(n.read<int>('n'), 0);
    await db.close();
  });

  test('DD-02: canonical amounts are accepted, others refused by CHECK',
      () async {
    final AppDatabase db = openInMemoryAppDatabase();
    final String max = '9' * 18;
    int i = 0;
    for (final String ok in <String>['0', '1', '-1', max, '-$max']) {
      await insertRaw(db, 'ok-${i++}', 'ok-$i', opening: ok);
    }
    for (final String bad in <String>[
      '007',
      '+5',
      '-0',
      '',
      '1.5',
      '1e3',
      ' 1',
      '1$max',
      '-1$max',
    ]) {
      await expectLater(insertRaw(db, 'bad-${i++}', 'bad-$i', opening: bad),
          throwsA(isA<Exception>()),
          reason: 'opening "$bad"');
    }
    await db.close();
  });

  test('foreign key: an account in an unknown currency is refused', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await expectLater(
        insertRaw(db, 'a', 'a', currency: 'XXX'), throwsA(isA<Exception>()));
    await db.close();
  });

  test('ux_accounts_active_name: the index refuses a second active row and '
      'allows it once the first is archived', () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await insertRaw(db, 'a', 'cash');
    await expectLater(insertRaw(db, 'b', 'cash'), throwsA(isA<Exception>()));
    await db.customStatement(
        "UPDATE accounts SET archived_at = '2026-12-17T06:00:00.000Z' "
        "WHERE id = 'a'");
    await insertRaw(db, 'b', 'cash');
    await db.close();
  });
}
