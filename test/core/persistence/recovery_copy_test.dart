// T-084: MG-02 recovery copy before a migration (DATA_MODEL §9 MG-02,
// MG-03; spike finding 9: header `user_version` without a connection).
// Synthetic data only.

import 'dart:io';
import 'dart:typed_data';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:bluehesab_mini/core/persistence/recovery_copy.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

/// A 100-byte SQLite header with [version] at offset 60 (nothing else).
Uint8List fakeHeader(int version, {bool magic = true}) {
  final Uint8List bytes = Uint8List(100);
  if (magic) {
    bytes.setAll(0, 'SQLite format 3'.codeUnits);
  }
  ByteData.sublistView(bytes).setUint32(60, version);
  return bytes;
}

/// A real database file at schema v1 with one settings row.
Future<File> v1File(Directory dir, {String name = 'app.sqlite'}) async {
  final File file = File('${dir.path}/$name');
  final AppDatabase db =
      openAppDatabase(file, migrations: appMigrations.sublist(0, 1));
  await db.customStatement(
      'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)',
      <Object?>['ui.theme', '"plum"', '2026-12-18T05:00:00.000Z']);
  await db.close();
  return file;
}

List<String> names(Directory dir) => dir
    .listSync()
    .map((FileSystemEntity e) => e.uri.pathSegments.lastWhere((s) => s.isNotEmpty))
    .toList()
  ..sort();

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t084_recovery_'));
  tearDown(() => dir.deleteSync(recursive: true));

  group('sqliteHeaderUserVersion (spike finding 9)', () {
    test('reads v1 and v2 files without opening a connection', () async {
      expect(sqliteHeaderUserVersion(await v1File(dir)), 1);
      final File v2 = File('${dir.path}/v2.sqlite');
      final AppDatabase db =
          openAppDatabase(v2, migrations: appMigrations.sublist(0, 2));
      expect(await db.userVersion(), 2);
      await db.close();
      expect(sqliteHeaderUserVersion(v2), 2);
    });

    test('null for a missing, short or non-SQLite file', () {
      expect(sqliteHeaderUserVersion(File('${dir.path}/none.sqlite')), isNull);
      final File short = File('${dir.path}/short.sqlite')
        ..writeAsBytesSync(fakeHeader(1).sublist(0, 99));
      expect(sqliteHeaderUserVersion(short), isNull);
      final File other = File('${dir.path}/other.sqlite')
        ..writeAsBytesSync(fakeHeader(1, magic: false));
      expect(sqliteHeaderUserVersion(other), isNull);
      final File fake = File('${dir.path}/fake.sqlite')
        ..writeAsBytesSync(fakeHeader(7));
      expect(sqliteHeaderUserVersion(fake), 7);
    });
  });

  test('recoveryStamp is fixed-width UTC with milliseconds', () {
    expect(recoveryStamp(DateTime.utc(2026, 12, 18, 5, 9, 3, 7)),
        '20261218T050903007Z');
    expect(recoveryStamp(DateTime.utc(2027, 1, 2, 23, 59, 59, 999)),
        '20270102T235959999Z');
  });

  test('MG-02: a v1 file is copied byte for byte before migrating to v2; '
      'the copy opens as v1 with its row', () async {
    final File file = await v1File(dir);
    final List<int> before = file.readAsBytesSync();

    final List<File> copies = copyForRecovery(file,
        targetVersion: 2, stamp: '20261218T050000000Z');
    expect(copies, hasLength(1));
    expect(copies.single.path,
        '${file.path}.recovery-v1-20261218T050000000Z');
    expect(copies.single.readAsBytesSync(), before);
    expect(file.readAsBytesSync(), before);

    final AppDatabase copy = openAppDatabase(copies.single,
        migrations: appMigrations.sublist(0, 1));
    expect(await copy.userVersion(), 1);
    final QueryRow row = await copy
        .customSelect("SELECT value FROM settings WHERE key = 'ui.theme'")
        .getSingle();
    expect(row.read<String>('value'), '"plum"');
    await copy.close();
  });

  test('no copy: missing file, version 0, at the target, newer (MG-03)',
      () async {
    const String stamp = '20261218T050000000Z';
    expect(
        copyForRecovery(File('${dir.path}/none.sqlite'),
            targetVersion: 2, stamp: stamp),
        isEmpty);
    for (final (int version, String name) in <(int, String)>[
      (0, 'zero.sqlite'),
      (2, 'same.sqlite'),
      (5, 'newer.sqlite'),
    ]) {
      final File f = File('${dir.path}/$name')
        ..writeAsBytesSync(fakeHeader(version));
      expect(copyForRecovery(f, targetVersion: 2, stamp: stamp), isEmpty,
          reason: name);
    }
    expect(names(dir).where((String n) => n.contains('.recovery-')), isEmpty);
  });

  test('MG-02 keep the last 3: chosen by stamp (v9/v10 mixed), sidecars '
      'go with their set, unrelated files stay', () {
    final File file = File('${dir.path}/app.sqlite');
    File('${dir.path}/other.sqlite.recovery-v1-20200101T000000000Z')
        .writeAsStringSync('unrelated');
    File('${dir.path}/app.sqlite.recovery-notes.txt')
        .writeAsStringSync('unrelated');
    final List<(int, String)> runs = <(int, String)>[
      (10, '20261218T050000001Z'),
      (9, '20261218T050000002Z'),
      (10, '20261218T050000003Z'),
      (9, '20261218T050000004Z'),
      (10, '20261218T050000005Z'),
    ];
    for (final (int version, String stamp) in runs) {
      file.writeAsBytesSync(fakeHeader(version));
      File('${file.path}-journal').writeAsStringSync('journal $stamp');
      expect(copyForRecovery(file, targetVersion: 11, stamp: stamp),
          hasLength(2));
    }
    expect(names(dir), <String>[
      'app.sqlite',
      'app.sqlite-journal',
      'app.sqlite.recovery-notes.txt',
      'app.sqlite.recovery-v10-20261218T050000003Z',
      'app.sqlite.recovery-v10-20261218T050000003Z-journal',
      'app.sqlite.recovery-v10-20261218T050000005Z',
      'app.sqlite.recovery-v10-20261218T050000005Z-journal',
      'app.sqlite.recovery-v9-20261218T050000004Z',
      'app.sqlite.recovery-v9-20261218T050000004Z-journal',
      'other.sqlite.recovery-v1-20200101T000000000Z',
    ]);
  });

  test('leftover -journal and -wal are copied under the copy name', () async {
    final File file = await v1File(dir);
    File('${file.path}-journal').writeAsBytesSync(<int>[1, 2, 3]);
    File('${file.path}-wal').writeAsBytesSync(<int>[4, 5]);
    const String stamp = '20261218T050000000Z';
    final List<File> copies =
        copyForRecovery(file, targetVersion: 2, stamp: stamp);
    final String base = '${file.path}.recovery-v1-$stamp';
    expect(copies.map((File f) => f.path),
        <String>[base, '$base-journal', '$base-wal']);
    expect(File('$base-journal').readAsBytesSync(), <int>[1, 2, 3]);
    expect(File('$base-wal').readAsBytesSync(), <int>[4, 5]);
  });

  test('an existing copy name is never overwritten: exception, nothing of '
      'the stamp written, original unchanged', () async {
    final File file = await v1File(dir);
    File('${file.path}-journal').writeAsBytesSync(<int>[9]);
    final List<int> before = file.readAsBytesSync();
    const String stamp = '20261218T050000000Z';
    final String base = '${file.path}.recovery-v1-$stamp';
    File('$base-journal').writeAsStringSync('taken');

    expect(() => copyForRecovery(file, targetVersion: 2, stamp: stamp),
        throwsA(isA<RecoveryCopyException>()));
    expect(File(base).existsSync(), isFalse);
    expect(File('$base-journal').readAsStringSync(), 'taken');
    expect(file.readAsBytesSync(), before);
  });
}
