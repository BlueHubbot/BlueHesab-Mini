// T-100: core step v5 (DATA_MODEL §5 `module_schema`; §9 MG-01, MG-04,
// MG-05; ADVISOR_REPLY-021 A). Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'schema_v3_test.dart' show account, masterSchema, releasedChecksums;
import 'schema_v4_test.dart' show releasedV3Checksum;

const String t0 = '2026-12-26T05:00:00.000Z';

/// v4 checksum as released (main `e721eaf`, before T-100; computed
/// independently with Python `hashlib` from that file's statements).
const String releasedV4Checksum =
    '206d7b532b2220deca18ac16a53dde00d045e443b86a8733b0e61d552869194a';

Future<void> moduleRow(AppDatabase db, String? moduleId, int version,
        {String? appliedAt = t0, String? checksum = 'sha'}) =>
    db.customStatement(
      'INSERT INTO module_schema (module_id, version, applied_at, checksum) '
      'VALUES (?, ?, ?, ?)',
      <Object?>[moduleId, version, appliedAt, checksum],
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t100_schema_'));
  tearDown(() => dir.deleteSync(recursive: true));

  final List<Migration> v5Steps = appMigrations.sublist(0, 5);

  test('MG-01: v1..v4 are unchanged; v5 is the one new step', () {
    expect(v5Steps.map((Migration m) => m.version), <int>[1, 2, 3, 4, 5]);
    expect(
        appMigrations.take(4).map((Migration m) => m.checksum).toList(),
        <String>[...releasedChecksums, releasedV3Checksum, releasedV4Checksum]);
    expect(moduleSchemaCoreVersion, 5);
  });

  test('§5 module_schema columns as in DATA_MODEL (ADVISOR_REPLY-021 A)',
      () async {
    final AppDatabase db = openInMemoryAppDatabase(migrations: v5Steps);
    final List<QueryRow> cols =
        await db.customSelect('PRAGMA table_info(module_schema)').get();
    expect(<String>[
      for (final QueryRow r in cols)
        '${r.read<String>('name')} ${r.read<String>('type')} '
            'notnull=${r.read<int>('notnull')} pk=${r.read<int>('pk')}',
    ], <String>[
      'module_id TEXT notnull=1 pk=1',
      'version INTEGER notnull=1 pk=2',
      'applied_at TEXT notnull=1 pk=0',
      'checksum TEXT notnull=1 pk=0',
    ]);
    await db.close();
  });

  test('§5 module_schema: one row per (module_id, version); version >= 1; '
      'columns required; current version = MAX(version)', () async {
    final AppDatabase db = openInMemoryAppDatabase(migrations: v5Steps);
    await moduleRow(db, 'budget', 1);
    await moduleRow(db, 'budget', 2);
    await moduleRow(db, 'debts', 1);
    await expectLater(moduleRow(db, 'budget', 1), throwsA(isA<Exception>()));
    await expectLater(moduleRow(db, 'budget', 0), throwsA(isA<Exception>()));
    await expectLater(moduleRow(db, null, 3), throwsA(isA<Exception>()));
    await expectLater(
        moduleRow(db, 'budget', 3, appliedAt: null), throwsA(isA<Exception>()));
    await expectLater(
        moduleRow(db, 'budget', 3, checksum: null), throwsA(isA<Exception>()));
    expect(await db.moduleVersion('budget'), 2);
    expect(await db.moduleVersion('debts'), 1);
    expect(await db.moduleVersion('absent'), 0);
    await db.close();
  });

  test('MG-04: a v4 file with an account upgrades to the same schema as a '
      'fresh v5; the account survives; user_version is the core version',
      () async {
    final File path = File('${dir.path}/app.sqlite');
    final AppDatabase v4 =
        openAppDatabase(path, migrations: appMigrations.sublist(0, 4));
    expect(await v4.userVersion(), 4);
    await account(v4, 'a');
    await v4.close();

    final AppDatabase upgraded = openAppDatabase(path, migrations: v5Steps);
    expect(await upgraded.userVersion(), 5);
    final AppDatabase fresh = openInMemoryAppDatabase(migrations: v5Steps);
    expect(await fresh.userVersion(), 5);
    expect(await masterSchema(upgraded), await masterSchema(fresh));
    expect(await masterSchema(upgraded),
        contains(startsWith('table module_schema:')));
    final QueryRow n = await upgraded
        .customSelect("SELECT count(*) AS n FROM accounts WHERE id = 'a'")
        .getSingle();
    expect(n.read<int>('n'), 1);
    final QueryRow m =
        await upgraded.customSelect('SELECT count(*) AS n FROM module_schema')
            .getSingle();
    expect(m.read<int>('n'), 0);
    await upgraded.close();
    await fresh.close();
  });
}
