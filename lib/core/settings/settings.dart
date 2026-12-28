// T-067: the settings use case (DATA_MODEL §6: typed, validated in the
// domain; unknown keys ignored, never deleted).
//
// UI and features read settings only through this class (AGENTS.md: no
// direct DB access from the UI).
// T-103: [Settings.isStored] for first-run defaults (MODULE_CONTRACT §4).

import 'dart:convert';

import 'setting_key.dart';
import 'settings_store.dart';

/// Reads and writes typed settings over a [SettingsStore].
final class Settings {
  /// [clock] gives the time written to `updated_at`; default: now.
  Settings(this._store, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final SettingsStore _store;
  final DateTime Function() _clock;

  /// The value of [key]; its default when the row is missing, is not valid
  /// JSON, or holds a value [key] does not accept. The row is not changed.
  Future<T> read<T extends Object>(SettingKey<T> key) async {
    final SettingRow? row = await _store.read(key.key);
    if (row == null) {
      return key.defaultValue;
    }
    final Object? json;
    try {
      json = jsonDecode(row.value);
    } on FormatException {
      return key.defaultValue;
    }
    return key.fromJson(json) ?? key.defaultValue;
  }

  /// Whether a row for [key] is stored, valid or not (T-103: first-run
  /// defaults of `modules.enabled`, MODULE_CONTRACT §4).
  Future<bool> isStored(SettingKey<Object> key) async =>
      await _store.read(key.key) != null;

  /// Stores [value] for [key] with `updated_at` = the clock in UTC.
  Future<void> write<T extends Object>(SettingKey<T> key, T value) =>
      _store.write(SettingRow(
        key.key,
        jsonEncode(key.toJson(value)),
        _clock().toUtc().toIso8601String(),
      ));
}
