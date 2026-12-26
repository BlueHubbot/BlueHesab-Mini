// T-100: module schema steps (DATA_MODEL §9 MG-05 with MG-01, MG-03,
// MG-04; MODULE_CONTRACT §5; ADVISOR_REPLY-021 Actions 2 and 4, Follow-ups;
// I-10). Probe modules only (no real module is wired yet; MDC-T7: the core
// imports none). Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'schema_v3_test.dart' show masterSchema;

const Migration probeStep1 = Migration(1, <String>[
  'CREATE TABLE m_probe_items (id TEXT PRIMARY KEY, label TEXT NOT NULL)',
]);
const Migration probeStep2 = Migration(2, <String>[
  'CREATE INDEX ix_m_probe_items_label ON m_probe_items(label)',
]);
const Migration otherStep1 = Migration(1, <String>[
  'CREATE TABLE m_other_notes (id TEXT PRIMARY KEY)',
]);

/// Creates a table, then fails: the whole launch must roll back.
const Migration failingStep = Migration(2, <String>[
  'CREATE TABLE m_probe_half (id TEXT)',
  'INSERT INTO m_probe_no_such_table (id) VALUES (1)',
]);

const ModuleMigrations probeV1 =
    ModuleMigrations('probe', <Migration>[probeStep1]);
const ModuleMigrations probeV2 =
    ModuleMigrations('probe', <Migration>[probeStep1, probeStep2]);
const ModuleMigrations other =
    ModuleMigrations('other', <Migration>[otherStep1]);

Future<List<(String, int, String, String)>> moduleRows(AppDatabase db) async {
  final List<QueryRow> rows = await db
      .customSelect('SELECT module_id, version, applied_at, checksum '
          'FROM module_schema ORDER BY module_id, version')
      .get();
  return <(String, int, String, String)>[
    for (final QueryRow r in rows)
      (
        r.read<String>('module_id'),
        r.read<int>('version'),
        r.read<String>('applied_at'),
        r.read<String>('checksum'),
      ),
  ];
}

Future<bool> hasTable(AppDatabase db, String name) async {
  final QueryRow row = await db
      .customSelect("SELECT count(*) AS n FROM sqlite_master WHERE name = '$name'")
      .getSingle();
  return row.read<int>('n') == 1;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t100_modules_'));
  tearDown(() => dir.deleteSync(recursive: true));
  File file(String name) => File('${dir.path}/$name');

  final List<Migration> v4Steps = appMigrations.sublist(0, 4);

  group('validation', () {
    test('module ids must be non-empty and unique', () {
      expect(
          () => openInMemoryAppDatabase(
              modules: const <ModuleMigrations>[probeV1, probeV2]),
          throwsArgumentError);
      expect(
          () => openInMemoryAppDatabase(modules: const <ModuleMigrations>[
                ModuleMigrations('', <Migration>[probeStep1]),
              ]),
          throwsArgumentError);
    });

    test('module step versions must be 1..n in order', () {
      expect(
          () => openInMemoryAppDatabase(modules: const <ModuleMigrations>[
                ModuleMigrations('probe', <Migration>[probeStep2]),
              ]),
          throwsArgumentError);
    });

    test('module steps need core step v5 (module_schema)', () {
      expect(
          () => openInMemoryAppDatabase(
              migrations: v4Steps,
              modules: const <ModuleMigrations>[probeV1]),
          throwsArgumentError);
    });
  });

  test('from empty: core steps, then module steps in module-list order, one '
      'module_schema row per step with applied_at and checksum; '
      'user_version stays the core version (MG-05)', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(),
        modules: const <ModuleMigrations>[probeV2, other],
        now: () => '2026-12-26T05:00:00.000Z');
    expect(await db.userVersion(), appMigrations.length);
    expect(await moduleRows(db), <(String, int, String, String)>[
      ('other', 1, '2026-12-26T05:00:00.000Z', otherStep1.checksum),
      ('probe', 1, '2026-12-26T05:00:00.000Z', probeStep1.checksum),
      ('probe', 2, '2026-12-26T05:00:00.000Z', probeStep2.checksum),
    ]);
    expect(await db.moduleVersion('probe'), 2);
    expect(await db.moduleVersion('other'), 1);
    expect(await hasTable(db, 'm_probe_items'), isTrue);
    expect(await hasTable(db, 'm_other_notes'), isTrue);
    await db.close();
  });

  test('MG-04: a v4 file and an empty database reach the same schema with '
      'the same module steps; core and module steps run on one open',
      () async {
    final File path = file('v4.sqlite');
    final AppDatabase v4 = openAppDatabase(path, migrations: v4Steps);
    expect(await v4.userVersion(), 4);
    await v4.close();

    final AppDatabase upgraded =
        openAppDatabase(path, modules: const <ModuleMigrations>[probeV2]);
    expect(await upgraded.userVersion(), appMigrations.length);
    expect(await upgraded.moduleVersion('probe'), 2);
    final AppDatabase fresh =
        openInMemoryAppDatabase(modules: const <ModuleMigrations>[probeV2]);
    expect(await masterSchema(upgraded), await masterSchema(fresh));
    await upgraded.close();
    await fresh.close();
  });

  test('MG-04: only module steps pending (core unchanged): they run on the '
      'next open and reach the same schema as a fresh database', () async {
    final File path = file('v5.sqlite');
    final AppDatabase first =
        openAppDatabase(path, modules: const <ModuleMigrations>[probeV1]);
    expect(await first.moduleVersion('probe'), 1);
    await first.customStatement(
        "INSERT INTO m_probe_items (id, label) VALUES ('p1', 'synthetic')");
    await first.close();

    final AppDatabase next = openAppDatabase(path,
        modules: const <ModuleMigrations>[probeV2, other]);
    expect(await next.userVersion(), appMigrations.length);
    expect(await next.moduleVersion('probe'), 2);
    expect(await next.moduleVersion('other'), 1);
    final QueryRow n = await next
        .customSelect('SELECT count(*) AS n FROM m_probe_items')
        .getSingle();
    expect(n.read<int>('n'), 1);
    final AppDatabase fresh = openInMemoryAppDatabase(
        modules: const <ModuleMigrations>[probeV2, other]);
    expect(await masterSchema(next), await masterSchema(fresh));
    await next.close();
    await fresh.close();

    // Nothing pending: a further open writes nothing.
    final List<int> bytes = path.readAsBytesSync();
    final AppDatabase again = openAppDatabase(path,
        modules: const <ModuleMigrations>[probeV2, other]);
    expect(await again.moduleVersion('probe'), 2);
    await again.close();
    expect(path.readAsBytesSync(), bytes);
  });

  test('a failing module step rolls back the whole launch, core step v5 '
      'included (MODULE_CONTRACT §5)', () async {
    final File path = file('rollback.sqlite');
    final AppDatabase v4 = openAppDatabase(path, migrations: v4Steps);
    await v4.userVersion();
    await v4.close();

    final AppDatabase failing = openAppDatabase(path,
        modules: const <ModuleMigrations>[
          ModuleMigrations('probe', <Migration>[probeStep1, failingStep]),
        ]);
    await expectLater(failing.userVersion(), throwsA(anything));
    await failing.close();

    final AppDatabase after = openAppDatabase(path, migrations: v4Steps);
    expect(await after.userVersion(), 4);
    expect(await hasTable(after, 'module_schema'), isFalse);
    expect(await hasTable(after, 'm_probe_items'), isFalse);
    expect(await hasTable(after, 'm_probe_half'), isFalse);
    await after.close();
  });

  test('a failing module-only step rolls back every module step of that '
      'launch', () async {
    final File path = file('rollback_modules.sqlite');
    final AppDatabase first = openAppDatabase(path);
    await first.userVersion();
    await first.close();

    final AppDatabase failing = openAppDatabase(path,
        modules: const <ModuleMigrations>[
          other,
          ModuleMigrations('probe', <Migration>[probeStep1, failingStep]),
        ]);
    await expectLater(failing.userVersion(), throwsA(anything));
    await failing.close();

    final AppDatabase after = openAppDatabase(path);
    expect(await moduleRows(after), isEmpty);
    expect(await hasTable(after, 'm_other_notes'), isFalse);
    expect(await hasTable(after, 'm_probe_items'), isFalse);
    expect(await hasTable(after, 'm_probe_half'), isFalse);
    await after.close();
  });

  test('negative control: an edited released module step is refused on open',
      () async {
    final File path = file('edited.sqlite');
    final AppDatabase db =
        openAppDatabase(path, modules: const <ModuleMigrations>[probeV1]);
    await db.userVersion();
    await db.close();

    final AppDatabase reopened =
        openAppDatabase(path, modules: <ModuleMigrations>[
      ModuleMigrations('probe', <Migration>[
        Migration(1, <String>[...probeStep1.statements, 'SELECT 1']),
      ]),
    ]);
    await expectLater(
        reopened.userVersion(), throwsA(isA<MigrationHistoryException>()));
    await reopened.close();
  });

  test('MG-03 for modules: a module recorded higher than the build is '
      'refused and the file is not modified', () async {
    final File path = file('newer_module.sqlite');
    final AppDatabase db =
        openAppDatabase(path, modules: const <ModuleMigrations>[probeV2]);
    await db.userVersion();
    await db.close();
    final List<int> bytes = path.readAsBytesSync();

    final AppDatabase refused =
        openAppDatabase(path, modules: const <ModuleMigrations>[probeV1, other]);
    await expectLater(
        refused.userVersion(),
        throwsA(isA<ModuleSchemaTooNewException>()
            .having((ModuleSchemaTooNewException e) => e.moduleId, 'moduleId',
                'probe')
            .having((ModuleSchemaTooNewException e) => e.fileVersion,
                'fileVersion', 2)
            .having((ModuleSchemaTooNewException e) => e.supportedVersion,
                'supportedVersion', 1)));
    await refused.close();
    expect(path.readAsBytesSync(), bytes);
  });

  test('MG-03 for modules is checked before a core upgrade writes anything',
      () async {
    final File path = file('newer_module_core_up.sqlite');
    final AppDatabase db =
        openAppDatabase(path, modules: const <ModuleMigrations>[probeV2]);
    await db.userVersion();
    await db.close();
    final List<int> bytes = path.readAsBytesSync();

    final int n = appMigrations.length;
    final AppDatabase refused = openAppDatabase(path,
        migrations: <Migration>[
          ...appMigrations,
          Migration(n + 1, const <String>['CREATE TABLE t100_probe (id TEXT)']),
        ],
        modules: const <ModuleMigrations>[probeV1]);
    await expectLater(refused.userVersion(),
        throwsA(isA<ModuleSchemaTooNewException>()));
    await refused.close();
    expect(path.readAsBytesSync(), bytes);
  });

  test('I-10: rows of a module absent from this build are left untouched and '
      'do not block opening', () async {
    final File path = file('absent.sqlite');
    final AppDatabase db = openAppDatabase(path,
        modules: const <ModuleMigrations>[probeV2, other]);
    await db.userVersion();
    final List<(String, int, String, String)> before = await moduleRows(db);
    await db.close();

    final AppDatabase withoutProbe =
        openAppDatabase(path, modules: const <ModuleMigrations>[other]);
    expect(await withoutProbe.moduleVersion('other'), 1);
    expect(await moduleRows(withoutProbe), before);
    expect(await hasTable(withoutProbe, 'm_probe_items'), isTrue);
    await withoutProbe.close();

    final AppDatabase noModules = openAppDatabase(path);
    expect(await moduleRows(noModules), before);
    await noModules.close();
  });
}
