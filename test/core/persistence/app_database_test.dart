// T-070: the app database (ADR-0003; DATA_MODEL §5, §9 MG-01, MG-03).
// v1 schema and history, newer file refused and untouched, edited step
// refused (negative control), SHA-256 per FIPS 180-4 (audit row of
// `crypto`). Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

Future<List<String>> columns(AppDatabase db, String table) async {
  final List<QueryRow> rows =
      await db.customSelect('PRAGMA table_info($table)').get();
  return <String>[
    for (final QueryRow r in rows)
      '${r.read<String>('name')} ${r.read<String>('type')} '
          'notnull=${r.read<int>('notnull')} pk=${r.read<int>('pk')}',
  ];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t070_db_'));
  tearDown(() => dir.deleteSync(recursive: true));
  File file(String name) => File('${dir.path}/$name');

  test('SHA-256 matches FIPS 180-4 vectors ("" and "abc")', () {
    expect(sha256Hex(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
    expect(sha256Hex('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
  });

  test('MG-01: from empty every step runs: settings (DATA_MODEL §5), '
      'user_version = steps, one history row per step with its checksum',
      () async {
    final AppDatabase db = openInMemoryAppDatabase();
    expect(await db.userVersion(), appMigrations.length);
    expect(await columns(db, 'settings'), <String>[
      'key TEXT notnull=0 pk=1',
      'value TEXT notnull=1 pk=0',
      'updated_at TEXT notnull=1 pk=0',
    ]);
    final List<QueryRow> history = await db
        .customSelect('SELECT version, applied_at, checksum '
            'FROM schema_migrations ORDER BY version')
        .get();
    expect(history, hasLength(appMigrations.length));
    for (int i = 0; i < history.length; i++) {
      expect(history[i].read<int>('version'), i + 1);
      expect(history[i].read<String>('checksum'), appMigrations[i].checksum);
      expect(history[i].read<String>('applied_at'), endsWith('Z'));
    }
    await db.close();
  });

  test('migration versions must be 1..n in order', () {
    expect(
      () => openInMemoryAppDatabase(
          migrations: const <Migration>[Migration(2, <String>['SELECT 1'])]),
      throwsArgumentError,
    );
  });

  test('a second step runs once, in order, on the next open (MG-01)', () async {
    final File path = file('app.sqlite');
    final int n = appMigrations.length;
    final AppDatabase current = openAppDatabase(path);
    expect(await current.userVersion(), n);
    await current.close();

    final List<Migration> withNext = <Migration>[
      ...appMigrations,
      Migration(n + 1, const <String>['CREATE TABLE t070_probe (id TEXT)']),
    ];
    final AppDatabase next = openAppDatabase(path, migrations: withNext);
    expect(await next.userVersion(), n + 1);
    final List<QueryRow> history = await next
        .customSelect('SELECT version FROM schema_migrations ORDER BY version')
        .get();
    expect(history.map((QueryRow r) => r.read<int>('version')),
        <int>[for (int v = 1; v <= n + 1; v++) v]);
    await next.close();
  });

  test('MG-03: a file newer than the build is refused and not modified',
      () async {
    final File path = file('newer.sqlite');
    final AppDatabase db = openAppDatabase(path);
    await db.customStatement(
        'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)',
        <Object?>['ui.theme', '"plum"', '2026-12-11T06:00:00.000Z']);
    await db.customStatement(
        'PRAGMA user_version = ${appMigrations.length + 1}');
    await db.close();
    final List<int> bytes = path.readAsBytesSync();

    final AppDatabase refused = openAppDatabase(path);
    await expectLater(
        refused.userVersion(), throwsA(isA<SchemaTooNewException>()));
    await refused.close();
    expect(path.readAsBytesSync(), bytes);
  });

  test('negative control: an edited released step is refused on open',
      () async {
    final File path = file('edited.sqlite');
    final AppDatabase db = openAppDatabase(path);
    await db.userVersion();
    await db.close();

    final List<Migration> edited = <Migration>[
      Migration(1, <String>[...appMigrations[0].statements, 'SELECT 1']),
      ...appMigrations.skip(1),
    ];
    final AppDatabase reopened = openAppDatabase(path, migrations: edited);
    await expectLater(
        reopened.userVersion(), throwsA(isA<MigrationHistoryException>()));
    await reopened.close();
  });
}
