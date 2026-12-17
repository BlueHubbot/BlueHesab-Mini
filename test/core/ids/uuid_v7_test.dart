// T-082: UUIDv7 record ids (DATA_MODEL §2; RFC 9562 §5.7).

import 'dart:math';

import 'package:bluehesab_mini/core/ids/uuid_v7.dart';
import 'package:flutter_test/flutter_test.dart';

final RegExp _shape = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');

void main() {
  test('shape: lowercase 8-4-4-4-12, version 7, variant 10', () {
    final UuidV7 ids = UuidV7();
    for (int i = 0; i < 200; i++) {
      expect(ids.next(), matches(_shape));
    }
  });

  test('the first 48 bits are the clock in Unix milliseconds', () {
    final DateTime t = DateTime.utc(2026, 12, 17, 5, 9, 30, 123);
    final String id = UuidV7(clock: () => t, random: Random(1)).next();
    final String hex = id.replaceAll('-', '').substring(0, 12);
    expect(int.parse(hex, radix: 16), t.millisecondsSinceEpoch);
  });

  test('a later clock sorts later as text (time-ordered ids)', () {
    final String a =
        UuidV7(clock: () => DateTime.utc(2026, 12, 17), random: Random(2))
            .next();
    final String b = UuidV7(
            clock: () => DateTime.utc(2026, 12, 17, 0, 0, 0, 1),
            random: Random(2))
        .next();
    expect(a.compareTo(b), lessThan(0));
  });

  test('values with the same clock are distinct (random part)', () {
    final DateTime t = DateTime.utc(2026, 12, 17);
    final UuidV7 ids = UuidV7(clock: () => t);
    final Set<String> seen = <String>{for (int i = 0; i < 1000; i++) ids.next()};
    expect(seen, hasLength(1000));
  });
}
