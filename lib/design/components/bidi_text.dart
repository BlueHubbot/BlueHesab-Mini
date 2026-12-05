// T-057: BidiText, the only way to build a direction island (7-16-7;
// RT-04, NC-01…NC-03). This file is one of the three places where direction
// controls may be written (RT-05, MC-14); they are written here as integer
// code points.

import 'package:flutter/widgets.dart';

/// `auto`: FSI (direction from the first strong character); `ltr`: LRI
/// (identifiers, e-mail, URL, code, every formatted number; table 7-16-7-b).
enum BidiMode { auto, ltr }

/// LEFT-TO-RIGHT ISOLATE.
const int _lri = 0x2066;

/// RIGHT-TO-LEFT ISOLATE.
const int _rli = 0x2067;

/// FIRST STRONG ISOLATE.
const int _fsi = 0x2068;

/// POP DIRECTIONAL ISOLATE.
const int _pdi = 0x2069;

/// LRM and RLM.
const int _lrm = 0x200E;
const int _rlm = 0x200F;

/// LRE … RLO (U+202A … U+202E).
const int _embedFirst = 0x202A;
const int _embedLast = 0x202E;

bool _isIsolateControl(int r) => r >= _lri && r <= _pdi;

bool _isDirectionMark(int r) =>
    _isIsolateControl(r) ||
    r == _lrm ||
    r == _rlm ||
    (r >= _embedFirst && r <= _embedLast);

/// A text value in its own direction island (7-16-7). It draws ready text
/// only (NC-01); role and colour come from the parent (`DefaultTextStyle`).
class BidiText extends StatelessWidget {
  const BidiText(this.text, {super.key, this.mode = BidiMode.auto});

  final String text;
  final BidiMode mode;

  /// The only string helper for islands (RT-04, NC-02): FSI (`auto`) or LRI
  /// (`ltr`), the text, PDI. Empty text stays empty; a text that is already
  /// one complete island is returned as it is (so the call is idempotent);
  /// U+2066…U+2069 inside the text are dropped, since a stray PDI would close
  /// the island early. U+202A…U+202E, LRM and RLM are kept: the closing PDI
  /// ends their effect inside the island.
  static String isolate(String text, {BidiMode mode = BidiMode.auto}) {
    if (text.isEmpty || _isCompleteIsland(text)) {
      return text;
    }
    final List<int> inner =
        text.runes.where((int r) => !_isIsolateControl(r)).toList();
    if (inner.isEmpty) {
      return '';
    }
    return String.fromCharCodes(
        <int>[mode == BidiMode.ltr ? _lri : _fsi, ...inner, _pdi]);
  }

  /// [text] without any direction control, for Semantics (NC-03).
  static String plain(String text) => String.fromCharCodes(
      text.runes.where((int r) => !_isDirectionMark(r)));

  static bool _isCompleteIsland(String text) {
    final List<int> r = text.runes.toList();
    if (r.length < 2) {
      return false;
    }
    final int first = r.first;
    if ((first != _lri && first != _rli && first != _fsi) || r.last != _pdi) {
      return false;
    }
    for (int i = 1; i < r.length - 1; i++) {
      if (_isIsolateControl(r[i])) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => Text(
        isolate(text, mode: mode),
        textAlign: TextAlign.start,
        semanticsLabel: plain(text),
      );
}
