// T-103: `StringListSettingKey` (DATA_MODEL §5 JSON arrays, §6
// `modules.enabled`) and `Settings.isStored` (MODULE_CONTRACT §4 first-run
// defaults). Negative controls: invalid rows read as the default and stay
// unchanged. Synthetic data only.

import 'package:bluehesab_mini/core/settings/setting_key.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

const StringListSettingKey key =
    StringListSettingKey('test.list', <String>['a']);

void main() {
  late InMemorySettingsStore store;
  late Settings settings;

  setUp(() {
    store = InMemorySettingsStore();
    settings = Settings(store, clock: () => DateTime.utc(2026, 12, 27));
  });

  Future<void> put(String json) =>
      store.write(SettingRow('test.list', json, '2026-12-01T00:00:00.000Z'));

  test('missing row: default, not stored', () async {
    expect(await settings.read(key), <String>['a']);
    expect(await settings.isStored(key), isFalse);
  });

  test('round trip keeps order and duplicates; stored as a JSON array',
      () async {
    await settings.write(key, <String>['b', 'a', 'b']);
    expect(await settings.read(key), <String>['b', 'a', 'b']);
    expect((await store.read('test.list'))!.value, '["b","a","b"]');
    expect(await settings.isStored(key), isTrue);
  });

  test('empty array is a valid value', () async {
    await put('[]');
    expect(await settings.read(key), isEmpty);
  });

  test('the value read cannot be changed', () async {
    await put('["x"]');
    final List<String> v = await settings.read(key);
    expect(() => v.add('y'), throwsUnsupportedError);
  });

  for (final String bad in <String>['"a"', '{"a":1}', '[1]', '["a",null]',
      'null', 'oops']) {
    test('invalid $bad: default, row unchanged, still counts as stored',
        () async {
      await put(bad);
      expect(await settings.read(key), <String>['a']);
      expect((await store.read('test.list'))!.value, bad);
      expect(await settings.isStored(key), isTrue);
    });
  }
}
