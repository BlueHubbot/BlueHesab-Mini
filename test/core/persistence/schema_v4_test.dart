// T-086: schema step v4 (DATA_MODEL §5 `idempotency`, §8; §9 MG-01, MG-04).
// Synthetic data only.

import 'dart:io';

import 'package:bluehesab_mini/core/persistence/app_database.dart';
import 'package:bluehesab_mini/core/persistence/app_schema.dart';
import 'package:bluehesab_mini/core/persistence/migration.dart';
import 'package:bluehesab_mini/core/persistence/open_app_database.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'schema_v3_test.dart' show account, masterSchema, releasedChecksums;

const String t0 = '2026-12-19T05:00:00.000Z';

Future<void> idem(AppDatabase db, String requestId, {String? kind = 'transaction'}) =>
    db.customStatement(
      'INSERT INTO idempotency (client_request_id, record_kind, record_id, '
      'created_at) VALUES (?, ?, ?, ?)',
      <Object?>[requestId, kind, 'tx-1', t0],
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('t086_schema_'));
  tearDown(() => dir.deleteSync(recursive: true));

  // T-100: pinned to steps 1..4 now that the build has later steps.
  final List<Migration> v4Steps = appMigrations.sublist(0, 4);

  test('MG-01: v1..v3 are unchanged; v4 is the one new step', () {
    expect(v4Steps.map((Migration m) => m.version), <int>[1, 2, 3, 4]);
    expect(
        appMigrations.take(3).map((Migration m) => m.checksum).toList(),
        <String>[...releasedChecksums, releasedV3Checksum]);
  });

  test('MG-04: a v3 file with an account and a transaction upgrades to the '
      'same schema as a fresh v4; both rows survive', () async {
    final File path = File('${dir.path}/app.sqlite');
    final AppDatabase v3 =
        openAppDatabase(path, migrations: appMigrations.sublist(0, 3));
    expect(await v3.userVersion(), 3);
    await account(v3, 'a');
    await v3.customStatement(
      'INSERT INTO transactions (id, kind, amount_minor, currency, '
      'account_id, occurred_on, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>['tx-1', 'expense', '1250000', 'IRR', 'a', '2026-12-19', t0, t0],
    );
    await v3.close();

    final AppDatabase upgraded = openAppDatabase(path, migrations: v4Steps);
    expect(await upgraded.userVersion(), 4);
    final AppDatabase fresh = openInMemoryAppDatabase(migrations: v4Steps);
    expect(await fresh.userVersion(), 4);
    expect(await masterSchema(upgraded), await masterSchema(fresh));
    expect(await masterSchema(upgraded),
        contains(startsWith('table idempotency:')));
    final QueryRow n = await upgraded
        .customSelect("SELECT count(*) AS n FROM transactions WHERE id = 'tx-1' "
            "AND amount_minor = '1250000'")
        .getSingle();
    expect(n.read<int>('n'), 1);
    final QueryRow m = await upgraded
        .customSelect("SELECT count(*) AS n FROM accounts WHERE id = 'a'")
        .getSingle();
    expect(m.read<int>('n'), 1);
    await upgraded.close();
    await fresh.close();
  });

  test('§5 idempotency: one row per client_request_id; columns required',
      () async {
    final AppDatabase db = openInMemoryAppDatabase();
    await idem(db, 'r1');
    await expectLater(idem(db, 'r1'), throwsA(isA<Exception>()));
    await expectLater(idem(db, 'r2', kind: null), throwsA(isA<Exception>()));
    final QueryRow n =
        await db.customSelect('SELECT count(*) AS n FROM idempotency').getSingle();
    expect(n.read<int>('n'), 1);
    await db.close();
  });
}

/// v3 checksum as released (main `f99d7e1`, before T-086; computed
/// independently from that file's statements).
const String releasedV3Checksum =
    'defa0c2d01ca9fe4bd5acf3ca7e1dc5c2d3a7f5455f840d7508dbb8f8224d58d';
