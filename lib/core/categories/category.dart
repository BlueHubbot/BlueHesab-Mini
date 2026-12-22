// T-091: the category entity (DATA_MODEL §5 `categories`; MVP_SCOPE F05).
//
// Domain values only. The icon is a logical id (ADR-UI-005) that is stored
// and returned unread; no icon name is chosen here.

/// `categories.kind` (DATA_MODEL §5). Transfers have no category.
enum CategoryKind {
  expense('expense'),
  income('income');

  const CategoryKind(this.code);

  /// The stored value.
  final String code;

  /// The kind stored as [code], or `null` when there is none.
  static CategoryKind? fromCode(String code) {
    for (final CategoryKind k in CategoryKind.values) {
      if (k.code == code) {
        return k;
      }
    }
    return null;
  }
}

/// One row of `categories`.
final class Category {
  const Category({
    required this.id,
    required this.kind,
    required this.name,
    required this.nameNorm,
    required this.iconId,
    required this.createdAt,
    required this.updatedAt,
    this.systemKey,
    this.sortOrder = 0,
    this.archivedAt,
  });

  /// UUIDv7 text (DATA_MODEL §2).
  final String id;

  /// Expense or income; fixed at creation.
  final CategoryKind kind;

  /// The name as the user typed it, without leading or trailing space.
  final String name;

  /// `normalizeForSearch(name)` (section 3-8, DD-10).
  final String nameNorm;

  /// Stable identity of a seeded category (§7); `null` for a user's own.
  final String? systemKey;

  /// Logical icon id (ADR-UI-005).
  final String iconId;

  /// `sort_order`; registration order breaks ties (§2).
  final int sortOrder;

  /// UTC ISO-8601 instants with milliseconds (DT-A).
  final String createdAt;
  final String updatedAt;

  /// Set when archived; categories are never deleted (DD-08).
  final String? archivedAt;

  /// Not archived.
  bool get isActive => archivedAt == null;

  /// This category with a new name, icon or archive time. The id, kind,
  /// `system_key`, order and creation time never change here.
  Category edited({
    required String updatedAt,
    String? name,
    String? nameNorm,
    String? iconId,
    String? archivedAt,
  }) =>
      Category(
        id: id,
        kind: kind,
        name: name ?? this.name,
        nameNorm: nameNorm ?? this.nameNorm,
        systemKey: systemKey,
        iconId: iconId ?? this.iconId,
        sortOrder: sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt,
        archivedAt: archivedAt ?? this.archivedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.kind == kind &&
      other.name == name &&
      other.nameNorm == nameNorm &&
      other.systemKey == systemKey &&
      other.iconId == iconId &&
      other.sortOrder == sortOrder &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.archivedAt == archivedAt;

  @override
  int get hashCode => Object.hash(id, kind, name, nameNorm, systemKey, iconId,
      sortOrder, createdAt, updatedAt, archivedAt);

  @override
  String toString() => 'Category($id, ${kind.code})';
}

/// Registration order (DATA_MODEL §2): `sort_order`, then `created_at`,
/// then `id`.
int compareCategoryOrder(Category a, Category b) {
  final int s = a.sortOrder.compareTo(b.sortOrder);
  if (s != 0) {
    return s;
  }
  final int c = a.createdAt.compareTo(b.createdAt);
  return c != 0 ? c : a.id.compareTo(b.id);
}
