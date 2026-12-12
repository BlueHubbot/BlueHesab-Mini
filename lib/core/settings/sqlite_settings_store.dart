// T-070: the SQLite adapter of the `SettingsStore` port (T-067; DATA_MODEL
// §5 `settings`, §6; ADR-0003).
//
// Raw rows only: types and validation stay in `Settings`. A row is never
// deleted, known key or not (DATA_MODEL §6). `write` updates in place, so
// the rowid of a key never changes and `readAll` (rowid order) lists rows in
// first-insertion order, like `InMemorySettingsStore`.

import 'package:drift/drift.dart';

import '../persistence/app_database.dart';
import 'settings_store.dart';

/// A [SettingsStore] over the `settings` table of [AppDatabase].
final class SqliteSettingsStore implements SettingsStore {
  SqliteSettingsStore(this._db);

  final AppDatabase _db;

  static SettingRow _row(QueryRow r) => SettingRow(
        r.read<String>('key'),
        r.read<String>('value'),
        r.read<String>('updated_at'),
      );

  @override
  Future<SettingRow?> read(String key) async {
    final QueryRow? r = await _db.customSelect(
      'SELECT key, value, updated_at FROM settings WHERE key = ?',
      variables: <Variable<Object>>[Variable<String>(key)],
    ).getSingleOrNull();
    return r == null ? null : _row(r);
  }

  @override
  Future<void> write(SettingRow row) => _db.customStatement(
        'INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?) '
        'ON CONFLICT(key) DO UPDATE SET value = excluded.value, '
        'updated_at = excluded.updated_at',
        <Object?>[row.key, row.value, row.updatedAt],
      );

  @override
  Future<List<SettingRow>> readAll() async {
    final List<QueryRow> rows = await _db
        .customSelect(
            'SELECT key, value, updated_at FROM settings ORDER BY rowid')
        .get();
    return List<SettingRow>.unmodifiable(rows.map(_row));
  }
}
