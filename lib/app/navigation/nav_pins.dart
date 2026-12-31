// T-108: the user's bottom-bar pins, stored in `nav.pins` (DATA_MODEL §6;
// BN-02, BN-08 state only).
//
// - Shape (D1 reading of DATA_MODEL §6, T-108 packet): a JSON array of
//   destination ids, as `modules.enabled`. Default `["assistant","tasks"]`
//   (BN-02) when the row is missing or not an array of strings; the row is
//   then left unchanged.
// - Reading maps known ids to [DestinationId] in stored order and skips any
//   other string; a read never rewrites the row (DATA_MODEL §6).
// - Disabling a module never writes this key: the pin list is not cleaned
//   (BN-02). `effectivePins` skips a disabled pin, so it comes back when its
//   module is enabled again.
// - Saving (BN-08) writes exactly the picks, in slot order: zero to two
//   distinct pinnable destinations. Fewer than two is valid; the fallback
//   list fills the rest (`effectivePins`).
//
// Platform-neutral: no `dart:io`, no widget.

import 'dart:async';

import 'package:bluehesab_mini/app/navigation/destination_catalog.dart';
import 'package:bluehesab_mini/app/navigation/navigation_lists.dart';
import 'package:bluehesab_mini/core/settings/setting_key.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';

/// The stored key of the pins (DATA_MODEL §6).
const String navPinsKeyName = 'nav.pins';

/// The typed `nav.pins` key; default: the BN-02 default pins.
final StringListSettingKey navPinsKey = StringListSettingKey(
  navPinsKeyName,
  List<String>.unmodifiable(
      <String>[for (final DestinationId id in defaultPins) id.name]),
);

/// Reads and saves the user's pins over [Settings].
final class NavPins {
  NavPins(this._settings);

  final Settings _settings;
  final StreamController<List<DestinationId>> _changes =
      StreamController<List<DestinationId>>.broadcast();

  /// The picks after each save made through this service (BN-08), so the
  /// bar can follow without a restart.
  Stream<List<DestinationId>> get changes => _changes.stream;

  /// The stored pins as [DestinationId]s, in stored order; strings that name
  /// no destination are skipped. Pass the result to `effectivePins` or
  /// `bottomBarDestinations` as is (BN-02).
  Future<List<DestinationId>> stored() async {
    final List<String> raw = await _settings.read(navPinsKey);
    return List<DestinationId>.unmodifiable(<DestinationId>[
      for (final String s in raw)
        if (_byName.containsKey(s)) _byName[s]!,
    ]);
  }

  /// BN-08: stores [picks] in slot order. Throws [ArgumentError], writing
  /// nothing, for more than [pinSlotCount] picks, a duplicate, or a
  /// destination that is not pinnable.
  Future<void> save(List<DestinationId> picks) async {
    if (picks.length > pinSlotCount) {
      throw ArgumentError.value(
          picks, 'picks', 'at most $pinSlotCount pins (BN-08)');
    }
    if (picks.toSet().length != picks.length) {
      throw ArgumentError.value(picks, 'picks', 'duplicate pin (BN-02)');
    }
    for (final DestinationId id in picks) {
      if (!destinationOf(id).pinnable) {
        throw ArgumentError.value(id, 'picks', 'not pinnable (5-1, BN-02)');
      }
    }
    final List<DestinationId> next = List<DestinationId>.unmodifiable(picks);
    await _settings.write(
        navPinsKey, <String>[for (final DestinationId id in next) id.name]);
    _changes.add(next);
  }

  /// Closes [changes].
  Future<void> dispose() => _changes.close();

  static final Map<String, DestinationId> _byName = <String, DestinationId>{
    for (final DestinationId id in DestinationId.values) id.name: id,
  };
}
