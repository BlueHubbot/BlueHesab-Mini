// T-091: the SQLite adapter of `CategoryRepository` (DATA_MODEL §5
// `categories`; ADR-0003: one writer connection).
//
// Each write reads, checks and writes in one transaction on the single
// writer; the unique index `ux_categories_active` stays as the backstop.

import 'package:drift/drift.dart';

import '../persistence/app_database.dart';
import 'category.dart';
import 'category_repository.dart';

/// A [CategoryRepository] over the `categories` table of [AppDatabase].
final class SqliteCategoryRepository implements CategoryRepository {
  SqliteCategoryRepository(this._db);

  final AppDatabase _db;

  static const String _columns = 'id, kind, name, name_norm, system_key, '
      'icon_id, sort_order, created_at, updated_at, archived_at';

  static Category _category(QueryRow r) {
    final CategoryKind? kind = CategoryKind.fromCode(r.read<String>('kind'));
    if (kind == null) {
      throw StateError('unknown kind in category row');
    }
    return Category(
      id: r.read<String>('id'),
      kind: kind,
      name: r.read<String>('name'),
      nameNorm: r.read<String>('name_norm'),
      systemKey: r.readNullable<String>('system_key'),
      iconId: r.read<String>('icon_id'),
      sortOrder: r.read<int>('sort_order'),
      createdAt: r.read<String>('created_at'),
      updatedAt: r.read<String>('updated_at'),
      archivedAt: r.readNullable<String>('archived_at'),
    );
  }

  @override
  Future<void> insert(Category c) => _db.transaction(() async {
        if (c.isActive) {
          await _checkFree(c.kind, c.nameNorm, exceptId: c.id);
        }
        await _db.customStatement(
          'INSERT INTO categories ($_columns) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          <Object?>[
            c.id,
            c.kind.code,
            c.name,
            c.nameNorm,
            c.systemKey,
            c.iconId,
            c.sortOrder,
            c.createdAt,
            c.updatedAt,
            c.archivedAt,
          ],
        );
      });

  @override
  Future<List<Category>> listActive(CategoryKind kind) async {
    final List<QueryRow> rows = await _db.customSelect(
      'SELECT $_columns FROM categories '
      'WHERE kind = ? AND archived_at IS NULL '
      'ORDER BY sort_order, created_at, id',
      variables: <Variable<Object>>[Variable<String>(kind.code)],
    ).get();
    return List<Category>.unmodifiable(rows.map(_category));
  }

  @override
  Future<Category?> byId(String id) async {
    final QueryRow? row = await _db.customSelect(
      'SELECT $_columns FROM categories WHERE id = ?',
      variables: <Variable<Object>>[Variable<String>(id)],
    ).getSingleOrNull();
    return row == null ? null : _category(row);
  }

  @override
  Future<Category> updateActive(
    String id, {
    required String name,
    required String nameNorm,
    required String iconId,
    required String at,
  }) =>
      _db.transaction(() async {
        final Category? current = await byId(id);
        if (current == null || !current.isActive) {
          throw CategoryNotActiveException(id);
        }
        if (current.name == name &&
            current.nameNorm == nameNorm &&
            current.iconId == iconId) {
          return current;
        }
        await _checkFree(current.kind, nameNorm, exceptId: id);
        await _db.customStatement(
          'UPDATE categories SET name = ?, name_norm = ?, icon_id = ?, '
          'updated_at = ? WHERE id = ?',
          <Object?>[name, nameNorm, iconId, at, id],
        );
        return current.edited(
            updatedAt: at, name: name, nameNorm: nameNorm, iconId: iconId);
      });

  @override
  Future<Category> archive(String id, String at) => _db.transaction(() async {
        final Category? current = await byId(id);
        if (current == null) {
          throw CategoryNotActiveException(id);
        }
        if (!current.isActive) {
          return current;
        }
        await _db.customStatement(
          'UPDATE categories SET archived_at = ?, updated_at = ? WHERE id = ?',
          <Object?>[at, at, id],
        );
        return current.edited(updatedAt: at, archivedAt: at);
      });

  Future<void> _checkFree(CategoryKind kind, String nameNorm,
      {required String exceptId}) async {
    final QueryRow? taken = await _db.customSelect(
      'SELECT 1 AS hit FROM categories WHERE kind = ? AND name_norm = ? '
      'AND id <> ? AND archived_at IS NULL',
      variables: <Variable<Object>>[
        Variable<String>(kind.code),
        Variable<String>(nameNorm),
        Variable<String>(exceptId),
      ],
    ).getSingleOrNull();
    if (taken != null) {
      throw DuplicateCategoryNameException(kind, nameNorm);
    }
  }
}
