// T-067: the storage port of the `settings` table (DATA_MODEL §5; ADR-0003).
//
// The port moves raw rows only; types and validation live in `Settings`
// (`settings.dart`). The SQLite adapter implements this port in a later
// packet; `InMemorySettingsStore` serves tests and the Style Guide.

/// One stored row: `settings(key, value, updated_at)`.
final class SettingRow {
  const SettingRow(this.key, this.value, this.updatedAt);

  /// `settings.key`.
  final String key;

  /// `settings.value`: a JSON-encoded scalar or array, as stored.
  final String value;

  /// `settings.updated_at`: UTC ISO-8601 text.
  final String updatedAt;

  @override
  bool operator ==(Object other) =>
      other is SettingRow &&
      other.key == key &&
      other.value == value &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(key, value, updatedAt);

  @override
  String toString() => 'SettingRow($key, $value, $updatedAt)';
}

/// Reads and writes `settings` rows. An implementation never deletes a row
/// it does not know (DATA_MODEL §6).
abstract interface class SettingsStore {
  /// The row with [key], or `null` when there is none.
  Future<SettingRow?> read(String key);

  /// Inserts or replaces the row with the same key.
  Future<void> write(SettingRow row);

  /// Every row, known keys or not (backup, DATA_MODEL §10).
  Future<List<SettingRow>> readAll();
}

/// A [SettingsStore] kept in memory, in insertion order.
final class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore([Iterable<SettingRow> rows = const <SettingRow>[]]) {
    for (final SettingRow r in rows) {
      _rows[r.key] = r;
    }
  }

  final Map<String, SettingRow> _rows = <String, SettingRow>{};

  @override
  Future<SettingRow?> read(String key) async => _rows[key];

  @override
  Future<void> write(SettingRow row) async {
    _rows[row.key] = row;
  }

  @override
  Future<List<SettingRow>> readAll() async =>
      List<SettingRow>.unmodifiable(_rows.values);
}
