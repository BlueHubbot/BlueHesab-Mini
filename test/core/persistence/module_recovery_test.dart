// T-102: the MG-02 hook before module-only steps (DATA_MODEL §9 MG-02 with
// MG-05: "the MG-02 recovery copy is also taken when only module steps are
// pending"). Probe modules only (MDC-T7: the core imports none). Synthetic
// data only.

import 'dart:io';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/persistence/recovery_copy.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'module_migrations_test.dart' show hasTable, moduleRows, probeV1;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t102_hook_'));
  tearDown(() => dir.deleteSync(recursive: true));
  File file(String name) => File('${dir.path}/$name');

  /// A current core file (v5) that no module step has touched yet.
  Future<File> coreOnlyFile() async {
    final File f = file('app.sqlite');
    final AppDatabase db = openAppDatabase(f);
    await db.customStatement(
        'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)',
        <Object?>['ui.theme', '"plum"', '2026-12-27T05:00:00.000Z']);
    await db.close();
    expect(sqliteHeaderUserVersion(f), appMigrations.length);
    return f;
  }

  group('AppDatabase.beforeModuleOnlySteps', () {
    test('runs once, before any write, when only module steps are pending; '
        'the file it sees equals the pre-open bytes', () async {
      final File f = await coreOnlyFile();
      final List<int> before = f.readAsBytesSync();
      final List<List<int>> seen = <List<int>>[];
      final AppDatabase db = openAppDatabase(f,
          modules: const <ModuleMigrations>[probeV1],
          beforeModuleOnlySteps: () async {
            seen.add(f.readAsBytesSync());
          });
      await db.userVersion();
      expect(seen, hasLength(1));
      expect(seen.single, before);
      expect(await hasTable(db, 'm_probe_items'), isTrue);
      expect((await moduleRows(db)).map((r) => '${r.$1} ${r.$2}'),
          <String>['probe 1']);
      await db.close();
    });

    test('not called on a fresh database, on a core upgrade (module steps in '
        'the same transaction) or when nothing is pending', () async {
      int calls = 0;
      Future<void> count() async {
        calls++;
      }

      final AppDatabase fresh = openAppDatabase(file('fresh.sqlite'),
          modules: const <ModuleMigrations>[probeV1],
          beforeModuleOnlySteps: count);
      await fresh.userVersion();
      expect(await hasTable(fresh, 'm_probe_items'), isTrue);
      await fresh.close();

      final File v4 = file('v4.sqlite');
      final AppDatabase old =
          openAppDatabase(v4, migrations: appMigrations.sublist(0, 4));
      await old.userVersion();
      await old.close();
      final AppDatabase upgraded = openAppDatabase(v4,
          modules: const <ModuleMigrations>[probeV1],
          beforeModuleOnlySteps: count);
      await upgraded.userVersion();
      expect(await hasTable(upgraded, 'm_probe_items'), isTrue);
      await upgraded.close();

      final AppDatabase again = openAppDatabase(v4,
          modules: const <ModuleMigrations>[probeV1],
          beforeModuleOnlySteps: count);
      await again.userVersion();
      await again.close();

      expect(calls, 0);
    });

    test('a throwing hook stops the open: nothing is written, the file is '
        'byte for byte unchanged', () async {
      final File f = await coreOnlyFile();
      final List<int> before = f.readAsBytesSync();
      final AppDatabase db = openAppDatabase(f,
          modules: const <ModuleMigrations>[probeV1],
          beforeModuleOnlySteps: () async =>
              throw const RecoveryCopyException('t102 injected'));
      await expectLater(db.userVersion(), throwsA(isA<RecoveryCopyException>()));
      await db.close();
      expect(f.readAsBytesSync(), before);

      final AppDatabase plain = openAppDatabase(f);
      expect(await hasTable(plain, 'm_probe_items'), isFalse);
      expect(await moduleRows(plain), isEmpty);
      await plain.close();
    });
  });

  group('copyForModuleRecovery', () {
    const String stamp = '20261227T050900001Z';

    test('copies a current file (no core step pending) byte for byte, under '
        'the MG-02 name with its header version', () async {
      final File f = await coreOnlyFile();
      final List<int> before = f.readAsBytesSync();
      final List<File> written = copyForModuleRecovery(f, stamp: stamp);
      final int v = appMigrations.length;
      expect(written.map((File w) => w.path),
          <String>['${f.path}.recovery-v$v-$stamp']);
      expect(written.single.readAsBytesSync(), before);
      expect(f.readAsBytesSync(), before);
    });

    test('nothing to copy: a missing, a non-SQLite or a version-0 file', () {
      expect(copyForModuleRecovery(file('missing.sqlite'), stamp: stamp),
          isEmpty);
      final File text = file('text.sqlite')..writeAsStringSync('not sqlite');
      expect(copyForModuleRecovery(text, stamp: stamp), isEmpty);
      final File empty = file('empty.sqlite')..writeAsBytesSync(<int>[]);
      expect(copyForModuleRecovery(empty, stamp: stamp), isEmpty);
      expect(
          dir.listSync().where(
              (FileSystemEntity e) => e.path.contains('.recovery-')),
          isEmpty);
    });

    test('a taken name is never overwritten (exception), and keep-3 '
        'pruning applies', () async {
      final File f = await coreOnlyFile();
      final int v = appMigrations.length;
      Directory('${f.path}.recovery-v$v-$stamp').createSync();
      expect(() => copyForModuleRecovery(f, stamp: stamp),
          throwsA(isA<RecoveryCopyException>()));
      Directory('${f.path}.recovery-v$v-$stamp').deleteSync();

      for (final String s in <String>[
        '20261227T050900001Z',
        '20261227T050900002Z',
        '20261227T050900003Z',
        '20261227T050900004Z',
      ]) {
        copyForModuleRecovery(f, stamp: s);
      }
      final List<String> names = dir
          .listSync()
          .map((FileSystemEntity e) => e.uri.pathSegments.last)
          .where((String n) => n.contains('.recovery-'))
          .toList()
        ..sort();
      expect(names, <String>[
        'app.sqlite.recovery-v$v-20261227T050900002Z',
        'app.sqlite.recovery-v$v-20261227T050900003Z',
        'app.sqlite.recovery-v$v-20261227T050900004Z',
      ]);
    });
  });
}
