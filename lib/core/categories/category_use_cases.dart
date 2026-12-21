// T-091: category use-cases (MVP_SCOPE F05; DATA_MODEL §5, DD-08, DD-10).
// The UI calls these, never the repository (CM-01). Names are unique per
// kind among active categories, after `normalizeForSearch` (3-8). None of
// these changes a transaction. Seeds (§7) are a later packet.

import '../accounts/account_use_cases.dart' show utcMillis;
import '../ids/uuid_v7.dart';
import '../text/search_normalize.dart';
import 'category.dart';
import 'category_repository.dart';

/// The trimmed name and its `normalizeForSearch` form. Throws
/// [BlankCategoryNameException] when nothing searchable is left.
(String, String) _checkedName(String raw) {
  final String trimmed = raw.trim();
  final String norm = normalizeForSearch(trimmed);
  if (norm.isEmpty) {
    throw const BlankCategoryNameException();
  }
  return (trimmed, norm);
}

/// The icon is picked, never typed: a blank id is a programming error.
void _checkIcon(String iconId) {
  if (iconId.trim().isEmpty) {
    throw ArgumentError.value(iconId, 'iconId', 'must not be blank');
  }
}

/// Creates a user category (`system_key` stays `null`).
final class CreateCategory {
  CreateCategory(this._repository, {DateTime Function()? clock, UuidV7? ids})
      : _clock = clock ?? DateTime.now,
        _ids = ids ?? UuidV7();

  final CategoryRepository _repository;
  final DateTime Function() _clock;
  final UuidV7 _ids;

  /// Returns the stored category.
  ///
  /// Throws [BlankCategoryNameException] or
  /// [DuplicateCategoryNameException] and stores nothing in that case.
  Future<Category> call({
    required CategoryKind kind,
    required String name,
    required String iconId,
  }) async {
    _checkIcon(iconId);
    final (String trimmed, String norm) = _checkedName(name);
    final String now = utcMillis(_clock());
    final Category category = Category(
      id: _ids.next(),
      kind: kind,
      name: trimmed,
      nameNorm: norm,
      iconId: iconId,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.insert(category);
    return category;
  }
}

/// Active categories of one kind in registration order.
final class ListActiveCategories {
  const ListActiveCategories(this._repository);

  final CategoryRepository _repository;

  Future<List<Category>> call(CategoryKind kind) =>
      _repository.listActive(kind);
}

/// Changes the name and icon of an active category. The kind is not
/// editable: the transactions of the category carry the same kind.
final class EditCategory {
  EditCategory(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final CategoryRepository _repository;
  final DateTime Function() _clock;

  /// Returns the stored category.
  ///
  /// Throws [BlankCategoryNameException], [DuplicateCategoryNameException]
  /// or [CategoryNotActiveException] and changes nothing in that case.
  Future<Category> call({
    required String id,
    required String name,
    required String iconId,
  }) async {
    _checkIcon(iconId);
    final (String trimmed, String norm) = _checkedName(name);
    return _repository.updateActive(id,
        name: trimmed, nameNorm: norm, iconId: iconId, at: utcMillis(_clock()));
  }
}

/// Archives a category (DD-08): it leaves the active list, its name becomes
/// free, and its transactions keep it. Calling it again changes nothing.
final class ArchiveCategory {
  ArchiveCategory(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final CategoryRepository _repository;
  final DateTime Function() _clock;

  /// Returns the archived category; throws [CategoryNotActiveException] when
  /// there is no such category.
  Future<Category> call(String id) =>
      _repository.archive(id, utcMillis(_clock()));
}
