// T-084: recovery copy of the database file before a migration (DATA_MODEL
// §9 MG-02; ADR-0003). Native only (dart:io): imported by
// `app_storage_native.dart` alone, so the web demo never compiles it
// (ADR-0009 §1).
//
// Promoted from the T-002 money spike (its `recovery.dart`; README
// finding 9): the schema version is read from the SQLite file header
// (offset 60, big-endian `user_version`), so no connection is opened before
// the copy. Changes on promotion (D0, T-084):
// - a leftover `-journal` or `-wal` file (unclean shutdown) is copied next
//   to the copy under the matching name instead of refusing, so the copy
//   set is as recoverable as the original and the app is never stuck;
// - the newest [copyForRecovery] `keep` sets are chosen by the fixed-width
//   UTC stamp (then the version), never by plain file-name order;
// - version 0 (an empty file) has nothing to recover: no copy.
// T-102: [copyForModuleRecovery] takes the same copy when the core is current
// but module steps are pending (MG-05: "the MG-02 recovery copy is also taken
// when only module steps are pending").

import 'dart:io';
import 'dart:typed_data';

/// The copy could not be written; no migration may run (MG-02).
final class RecoveryCopyException implements Exception {
  const RecoveryCopyException(this.message);

  /// What failed.
  final String message;

  @override
  String toString() => 'RecoveryCopyException: $message';
}

/// The sidecar files SQLite may leave beside a database after an unclean
/// shutdown; each is copied with the database when present.
const List<String> recoverySidecarSuffixes = <String>['-journal', '-wal'];

/// `user_version` from the 100-byte header of [file]; null when the file
/// is missing, shorter than a header, or not an SQLite 3 database.
int? sqliteHeaderUserVersion(File file) {
  if (!file.existsSync()) {
    return null;
  }
  final RandomAccessFile handle = file.openSync();
  try {
    final Uint8List header = handle.readSync(100);
    const String magic = 'SQLite format 3';
    if (header.length < 100 || header[magic.length] != 0) {
      return null;
    }
    for (int i = 0; i < magic.length; i++) {
      if (header[i] != magic.codeUnitAt(i)) {
        return null;
      }
    }
    return ByteData.sublistView(header).getUint32(60);
  } finally {
    handle.closeSync();
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Fixed-width UTC stamp `yyyyMMddTHHmmssSSSZ` of [time] (D0, T-084).
String recoveryStamp(DateTime time) {
  final DateTime u = time.toUtc();
  return '${u.year.toString().padLeft(4, '0')}${_two(u.month)}${_two(u.day)}'
      'T${_two(u.hour)}${_two(u.minute)}${_two(u.second)}'
      '${u.millisecond.toString().padLeft(3, '0')}Z';
}

String _baseName(File f) => f.uri.pathSegments.last;

/// Copies [database] to `<name>.recovery-v<version>-<stamp>` (and each
/// present sidecar to the same name plus its suffix) when its header
/// version is between 1 and [targetVersion] − 1, then keeps the newest
/// [keep] copy sets (MG-02). Returns the files written, the main copy
/// first; empty when no migration is pending (missing file, version 0, at
/// or above the target — a newer file is MG-03's refusal, not a copy).
///
/// Throws [RecoveryCopyException] when a copy cannot be written or its name
/// is taken; nothing of this stamp is left behind and [database] is never
/// modified.
List<File> copyForRecovery(
  File database, {
  required int targetVersion,
  required String stamp,
  int keep = 3,
}) {
  final int? version = sqliteHeaderUserVersion(database);
  if (version == null || version == 0 || version >= targetVersion) {
    return const <File>[];
  }
  return _copySet(database, version, stamp, keep);
}

/// The MG-02 copy before module-only steps (MG-05; T-102): copies
/// [database] (and its present sidecars) to
/// `<name>.recovery-v<version>-<stamp>` whatever its header version, as
/// long as it is an SQLite file with version 1 or higher, then keeps the
/// newest [keep] copy sets. The caller decides that module steps are
/// pending; call it while nothing has been written (no open transaction).
/// Returns the files written, the main copy first; empty for a missing,
/// non-SQLite or version-0 file.
///
/// Throws [RecoveryCopyException] as [copyForRecovery] does.
List<File> copyForModuleRecovery(
  File database, {
  required String stamp,
  int keep = 3,
}) {
  final int? version = sqliteHeaderUserVersion(database);
  if (version == null || version == 0) {
    return const <File>[];
  }
  return _copySet(database, version, stamp, keep);
}

List<File> _copySet(File database, int version, String stamp, int keep) {
  final String copyPath = '${database.path}.recovery-v$version-$stamp';
  final List<(File, String)> plan = <(File, String)>[
    (database, copyPath),
    for (final String suffix in recoverySidecarSuffixes)
      if (File('${database.path}$suffix').existsSync())
        (File('${database.path}$suffix'), '$copyPath$suffix'),
  ];
  for (final (File _, String target) in plan) {
    if (FileSystemEntity.typeSync(target) != FileSystemEntityType.notFound) {
      throw RecoveryCopyException('$target already exists');
    }
  }
  final List<File> written = <File>[];
  try {
    for (final (File source, String target) in plan) {
      written.add(source.copySync(target));
    }
  } on FileSystemException catch (e) {
    for (final File f in written) {
      try {
        f.deleteSync();
      } on FileSystemException catch (_) {
        // Best effort: the open stops either way.
      }
    }
    throw RecoveryCopyException('copy failed: ${e.message} (${e.path})');
  }
  _prune(database, keep);
  return written;
}

final class _CopySet {
  _CopySet(this.stamp, this.version);
  final String stamp;
  final int version;
  final List<File> files = <File>[];
}

/// Deletes the oldest copy sets of [database] beyond [keep]. A file that
/// cannot be deleted is left; pruning never blocks opening (D0, T-084).
void _prune(File database, int keep) {
  final String name = RegExp.escape(_baseName(database));
  final RegExp pattern =
      RegExp('^$name\\.recovery-v([0-9]+)-([0-9]{8}T[0-9]{9}Z)(-journal|-wal)?\$');
  final Map<String, _CopySet> sets = <String, _CopySet>{};
  for (final FileSystemEntity e in database.parent.listSync()) {
    if (e is! File) {
      continue;
    }
    final RegExpMatch? m = pattern.firstMatch(_baseName(e));
    if (m == null) {
      continue;
    }
    final String key = '${m.group(2)}-${m.group(1)}';
    sets
        .putIfAbsent(key, () => _CopySet(m.group(2)!, int.parse(m.group(1)!)))
        .files
        .add(e);
  }
  final List<_CopySet> ordered = sets.values.toList()
    ..sort((_CopySet a, _CopySet b) {
      final int byStamp = a.stamp.compareTo(b.stamp);
      return byStamp != 0 ? byStamp : a.version.compareTo(b.version);
    });
  for (int i = 0; i < ordered.length - keep; i++) {
    for (final File f in ordered[i].files) {
      try {
        f.deleteSync();
      } on FileSystemException catch (_) {
        // Left for the next prune.
      }
    }
  }
}
