// T-082: record ids (DATA_MODEL §2): UUIDv7 (RFC 9562 §5.7) as lowercase
// hyphenated text, generated on the client.
//
// No dependency (CB-9): 48-bit Unix milliseconds, then random bits from
// `Random.secure`. Only `%` and `~/` on values below 2^53 are used, never
// bit shifts above 32 bits, so the result is the same on web (JS numbers)
// and native.

import 'dart:math';

/// Makes UUIDv7 strings. Tests may pass a fixed [clock] and [random].
final class UuidV7 {
  UuidV7({DateTime Function()? clock, Random? random})
      : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  final DateTime Function() _clock;
  final Random _random;

  /// A new id, e.g. `0193c2d4-5e6f-7a1b-9c2d-3e4f5a6b7c8d`.
  String next() {
    final List<int> b = List<int>.filled(16, 0);
    int ms = _clock().toUtc().millisecondsSinceEpoch;
    if (ms < 0) {
      throw StateError('clock before 1970');
    }
    for (int i = 5; i >= 0; i--) {
      b[i] = ms % 256;
      ms ~/= 256;
    }
    for (int i = 6; i < 16; i++) {
      b[i] = _random.nextInt(256);
    }
    b[6] = 0x70 | (b[6] & 0x0F); // version 7
    b[8] = 0x80 | (b[8] & 0x3F); // variant 10
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < 16; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) {
        out.write('-');
      }
      out.write(b[i].toRadixString(16).padLeft(2, '0'));
    }
    return out.toString();
  }
}
