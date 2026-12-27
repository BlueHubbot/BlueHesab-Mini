// T-067: one typed setting (DATA_MODEL §5 `settings`, §6).
//
// A setting is stored as one row `settings(key, value, updated_at)` whose
// `value` is JSON-encoded (scalar/array/object, DATA_MODEL §5). The domain
// owns the type, the default and the validation (DATA_MODEL §6: "typed,
// validated in the domain"); storage only sees strings (`settings_store.dart`).

import '../money/money.dart';

/// A typed setting: the stored [key], its [defaultValue] and a JSON codec.
///
/// [fromJson] returns `null` for any value it does not accept (wrong JSON
/// type, unknown enum name, unknown currency code); the reader then uses
/// [defaultValue] and leaves the stored row untouched.
abstract class SettingKey<T extends Object> {
  const SettingKey(this.key, this.defaultValue);

  /// The stored key (`settings.key`, DATA_MODEL §6), for example `ui.calendar`.
  final String key;

  /// The value used when the row is missing or not valid.
  final T defaultValue;

  /// The typed value of a decoded JSON [json], or `null` when not valid.
  T? fromJson(Object? json);

  /// The JSON value stored for [value] (before `jsonEncode`): a scalar, an
  /// array or an object (DATA_MODEL §5); `null` only for a key whose type
  /// has an explicit "none" value (`ui.customTheme`, T-069).
  Object? toJson(T value);

  @override
  String toString() => 'SettingKey($key)';
}

/// A setting whose values are the names of the enum [E] (`"toman"`).
final class EnumSettingKey<E extends Enum> extends SettingKey<E> {
  const EnumSettingKey(super.key, super.defaultValue, this.values);

  /// Every accepted value; the stored string is [Enum.name].
  final List<E> values;

  @override
  E? fromJson(Object? json) {
    if (json is! String) {
      return null;
    }
    for (final E v in values) {
      if (v.name == json) {
        return v;
      }
    }
    return null;
  }

  @override
  Object toJson(E value) => value.name;
}

/// A JSON `true`/`false` setting.
final class BoolSettingKey extends SettingKey<bool> {
  const BoolSettingKey(super.key, super.defaultValue);

  @override
  bool? fromJson(Object? json) => json is bool ? json : null;

  @override
  Object toJson(bool value) => value;
}

/// A currency of the DD-01 table, stored as its code (`"IRR"`).
final class CurrencySettingKey extends SettingKey<Currency> {
  const CurrencySettingKey(super.key, super.defaultValue);

  @override
  Currency? fromJson(Object? json) =>
      json is String ? Currency.fromCode(json) : null;

  @override
  Object toJson(Currency value) => value.code;
}

/// A JSON array of strings (T-103: `modules.enabled`, DATA_MODEL §6). A
/// value that is not an array, or holds anything but strings, is not valid.
/// Order and duplicates are kept as stored; the owner of the key decides
/// what they mean.
final class StringListSettingKey extends SettingKey<List<String>> {
  const StringListSettingKey(super.key, super.defaultValue);

  @override
  List<String>? fromJson(Object? json) {
    if (json is! List<Object?>) {
      return null;
    }
    final List<String> out = <String>[];
    for (final Object? e in json) {
      if (e is! String) {
        return null;
      }
      out.add(e);
    }
    return List<String>.unmodifiable(out);
  }

  @override
  Object toJson(List<String> value) => List<String>.of(value);
}
