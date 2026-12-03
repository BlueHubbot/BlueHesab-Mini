// T-053: the central text normaliser for search (section 3-8).
//
// The same function is applied to the query and to the indexed text; it is
// pure and never changes stored user text (3-8). Characters are matched by
// code point, never by Persian literals (MC-17).

/// Normalises [text] for search comparison with the six steps of 3-8, in
/// order:
/// 1. Arabic yeh U+064A and alef maksura U+0649 → Persian yeh U+06CC; Arabic
///    kaf U+0643 → keheh U+06A9; teh marbuta U+0629 → heh U+0647.
/// 2. Alef with madda U+0622, hamza above U+0623, hamza below U+0625 and
///    wasla U+0671 → alef U+0627 (comparison only).
/// 3. Persian U+06F0…U+06F9 and Arabic-Indic U+0660…U+0669 digits → `0`…`9`.
/// 4. Tatweel U+0640 and the marks U+064B…U+065F and U+0670 are removed.
/// 5. Zero-width non-joiner U+200C and zero-width joiner U+200D are removed.
/// 6. Every run of white space (no-break space included) → one space,
///    leading and trailing space removed; Latin letters → lower case.
String normalizeForSearch(String text) {
  final StringBuffer out = StringBuffer();
  bool pendingSpace = false;
  for (final int rune in text.runes) {
    final int c = _digitToAscii(_toBareAlef(_toPersianLetter(rune)));
    if (_isRemovedMark(c) || c == 0x200C || c == 0x200D) {
      continue;
    }
    if (_isWhiteSpace(c)) {
      pendingSpace = out.isNotEmpty;
      continue;
    }
    if (pendingSpace) {
      out.writeCharCode(0x0020);
      pendingSpace = false;
    }
    _writeLowerLatin(out, c);
  }
  return out.toString();
}

/// Step 1.
int _toPersianLetter(int c) => switch (c) {
      0x064A || 0x0649 => 0x06CC,
      0x0643 => 0x06A9,
      0x0629 => 0x0647,
      _ => c,
    };

/// Step 2.
int _toBareAlef(int c) => switch (c) {
      0x0622 || 0x0623 || 0x0625 || 0x0671 => 0x0627,
      _ => c,
    };

/// Step 3.
int _digitToAscii(int c) {
  if (c >= 0x06F0 && c <= 0x06F9) {
    return 0x0030 + c - 0x06F0;
  }
  if (c >= 0x0660 && c <= 0x0669) {
    return 0x0030 + c - 0x0660;
  }
  return c;
}

/// Step 4.
bool _isRemovedMark(int c) =>
    c == 0x0640 || (c >= 0x064B && c <= 0x065F) || c == 0x0670;

/// Step 6: the Unicode White_Space code points.
bool _isWhiteSpace(int c) =>
    (c >= 0x0009 && c <= 0x000D) ||
    c == 0x0020 ||
    c == 0x0085 ||
    c == 0x00A0 ||
    c == 0x1680 ||
    (c >= 0x2000 && c <= 0x200A) ||
    c == 0x2028 ||
    c == 0x2029 ||
    c == 0x202F ||
    c == 0x205F ||
    c == 0x3000;

/// Step 6: Latin letters (Basic Latin to Latin Extended-B, below U+0250) to
/// lower case; every other code point unchanged (T-053, D0).
void _writeLowerLatin(StringBuffer out, int c) {
  if (c >= 0x0250) {
    out.writeCharCode(c);
    return;
  }
  out.write(String.fromCharCode(c).toLowerCase());
}
