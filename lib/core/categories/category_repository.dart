// T-091: the storage port for categories (DATA_MODEL §5 `categories`,
// `ux_categories_active`; DD-08) and its in-memory adapter (tests; the web
// demo keeps no finance data in a file, ADR-0009). The SQLite adapter is
// `sqlite_category_repository.dart`; both pass the same test suite.

import 'category.dart';

/// Why a category was not created or changed.
sealed class CategoryException implements Exception {
  const CategoryException();
}

/// The name is empty after `normalizeForSearch` (3-8).
final class BlankCategoryNameException extends CategoryException {
  const BlankCategoryNameException();

  @override
  String toString() => 'BlankCategoryNameException';
}

/// Another active category of the same kind has the same normalised name
/// (`ux_categories_active`).
final class DuplicateCategoryNameException extends CategoryException {
  const DuplicateCategoryNameException(this.kind, this.nameNorm);

  /// The kind in which the name is taken.
  final CategoryKind kind;

  /// The normalised name that is taken.
  final String nameNorm;

  @override
  String toString() =>
      'DuplicateCategoryNameException(${kind.code}, $nameNorm)';
}

/// There is no active category with this id: it never existed, or it is
/// archived.
final class CategoryNotActiveException extends CategoryException {
  const CategoryNotActiveException(this.id);

  /// The id that was asked for.
  final String id;

  @override
  String toString() => 'CategoryNotActiveException($id)';
}

/// Reads and writes `categories` rows. There is no delete (DD-08).
abstract interface class CategoryRepository {
  /// Stores [category]. When it is active and an active category of the same
  /// kind has the same [Category.nameNorm], throws
  /// [DuplicateCategoryNameException] and stores nothing.
  Future<void> insert(Category category);

  /// Active categories of [kind] in registration order
  /// ([compareCategoryOrder]).
  Future<List<Category>> listActive(CategoryKind kind);

  /// The row with [id], archived ones included (DD-08: transactions keep
  /// their category); `null` when there is none.
  Future<Category?> byId(String id);

  /// Changes the name and icon of the active category [id] at [at] (UTC
  /// millis text) and returns the stored category. When nothing differs, the
  /// row is left as it is, `updated_at` included.
  ///
  /// Throws [CategoryNotActiveException] when no active category has [id],
  /// and [DuplicateCategoryNameException] when another active category of
  /// the same kind has [nameNorm]; nothing changes in either case.
  Future<Category> updateActive(
    String id, {
    required String name,
    required String nameNorm,
    required String iconId,
    required String at,
  });

  /// Archives the category [id] at [at]; the row stays (DD-08). A category
  /// archived before keeps its first archive time.
  ///
  /// Throws [CategoryNotActiveException] when there is no such category.
  Future<Category> archive(String id, String at);
}

/// A [CategoryRepository] kept in memory.
final class InMemoryCategoryRepository implements CategoryRepository {
  InMemoryCategoryRepository();

  final List<Category> _rows = <Category>[];

  @override
  Future<void> insert(Category category) async {
    if (category.isActive) {
      _checkFree(category.kind, category.nameNorm, exceptId: category.id);
    }
    if (_indexOf(category.id) >= 0) {
      throw StateError('duplicate category id');
    }
    _rows.add(category);
  }

  @override
  Future<List<Category>> listActive(CategoryKind kind) async {
    final List<Category> active = _rows
        .where((Category c) => c.isActive && c.kind == kind)
        .toList()
      ..sort(compareCategoryOrder);
    return List<Category>.unmodifiable(active);
  }

  @override
  Future<Category?> byId(String id) async {
    final int i = _indexOf(id);
    return i < 0 ? null : _rows[i];
  }

  @override
  Future<Category> updateActive(
    String id, {
    required String name,
    required String nameNorm,
    required String iconId,
    required String at,
  }) async {
    final int i = _indexOf(id);
    if (i < 0 || !_rows[i].isActive) {
      throw CategoryNotActiveException(id);
    }
    final Category current = _rows[i];
    if (current.name == name &&
        current.nameNorm == nameNorm &&
        current.iconId == iconId) {
      return current;
    }
    _checkFree(current.kind, nameNorm, exceptId: id);
    return _rows[i] = current.edited(
        updatedAt: at, name: name, nameNorm: nameNorm, iconId: iconId);
  }

  @override
  Future<Category> archive(String id, String at) async {
    final int i = _indexOf(id);
    if (i < 0) {
      throw CategoryNotActiveException(id);
    }
    final Category current = _rows[i];
    if (!current.isActive) {
      return current;
    }
    return _rows[i] = current.edited(updatedAt: at, archivedAt: at);
  }

  void _checkFree(CategoryKind kind, String nameNorm,
      {required String exceptId}) {
    if (_rows.any((Category c) =>
        c.id != exceptId &&
        c.isActive &&
        c.kind == kind &&
        c.nameNorm == nameNorm)) {
      throw DuplicateCategoryNameException(kind, nameNorm);
    }
  }

  int _indexOf(String id) => _rows.indexWhere((Category c) => c.id == id);
}
