// T-013: which theme the app paints, and when it may change
// (ADR-UI-011 §1–§2; DATA_MODEL §6 theme keys).
//
// The controller asks the `ThemeSettings` use case (T-069) and never reads
// settings rows itself (AGENTS.md). ADR-UI-011 §2: the switch never happens
// while a sheet or a form is open. Each open sheet or form holds the
// controller; a new theme found meanwhile waits as `pending` and is applied
// when the last hold is released — closing the last sheet or form is the
// "next screen change".

import 'package:bluehesab_mini/core/settings/theme_settings.dart';
import 'package:flutter/foundation.dart';

/// Keeps the applied theme and defers changes while held.
final class AppThemeController extends ChangeNotifier {
  /// [clock] gives the local time for the schedule; default: now.
  AppThemeController(this._themes, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final ThemeSettings _themes;
  final DateTime Function() _clock;

  EffectiveTheme _applied = ThemeSettings.fallback;
  EffectiveTheme? _pending;
  int _holds = 0;
  bool _disposed = false;

  /// The theme being painted. Before the first [refresh]: Ivory.
  EffectiveTheme get applied => _applied;

  /// A theme waiting for the last hold to be released, or null.
  EffectiveTheme? get pending => _pending;

  /// Whether a sheet or form is open (at least one unreleased hold).
  bool get isHeld => _holds > 0;

  /// Reads the theme in effect now; applies it at once when nothing holds
  /// the controller, otherwise keeps it as [pending].
  Future<void> refresh() async {
    final EffectiveTheme next = await _themes.effectiveAt(_clock());
    if (_disposed) {
      return;
    }
    if (next == _applied) {
      _pending = null;
      return;
    }
    if (_holds > 0) {
      _pending = next;
      return;
    }
    _apply(next);
  }

  /// Holds the theme while a sheet or form is open. Release the returned
  /// hold exactly when it closes (releasing twice has no effect).
  ThemeHold hold() {
    _holds++;
    return ThemeHold._(this);
  }

  void _release() {
    _holds--;
    final EffectiveTheme? next = _pending;
    if (_holds == 0 && next != null && !_disposed) {
      _apply(next);
    }
  }

  void _apply(EffectiveTheme next) {
    _applied = next;
    _pending = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// One open sheet or form (see [AppThemeController.hold]).
final class ThemeHold {
  ThemeHold._(this._controller);

  final AppThemeController _controller;
  bool _released = false;

  /// Whether [release] was called.
  bool get isReleased => _released;

  /// Ends this hold; the last release applies a pending theme.
  void release() {
    if (_released) {
      return;
    }
    _released = true;
    _controller._release();
  }
}
