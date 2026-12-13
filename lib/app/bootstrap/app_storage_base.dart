// T-075: what the composition root gets from app storage (ADR-0003,
// ADR-0009 §1). Platform-neutral: no `dart:io`, `dart:ffi` or drift native
// import here, so the web demo compiles it.

import 'package:bluehesab_mini/core/settings/settings_store.dart';

/// The settings store the app runs on, and how it was obtained.
final class AppStorage {
  /// A store backed by the app database file; [close] closes the one
  /// writer connection (ADR-0003).
  AppStorage.persistent(this.settings, Future<void> Function() close)
      : persistent = true,
        openError = null,
        _close = close;

  /// A store that lives in memory only: the web demo (ADR-0009 §1), or a
  /// native start whose database could not be opened ([openError] set; the
  /// file is left untouched, MG-03).
  AppStorage.memory({this.openError})
      : settings = InMemorySettingsStore(),
        persistent = false,
        _close = _noop;

  /// The store `Settings` reads and writes.
  final SettingsStore settings;

  /// Whether settings survive a restart.
  final bool persistent;

  /// Why the database file was not used, or null. Kept for the error page of
  /// a later packet (MG-02/MG-03 "recoverable error"); nothing shows it yet.
  final Object? openError;

  final Future<void> Function() _close;

  /// Releases the database connection, if any.
  Future<void> close() => _close();

  static Future<void> _noop() async {}
}
