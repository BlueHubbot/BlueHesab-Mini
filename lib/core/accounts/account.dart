// T-082: the account entity (DATA_MODEL §5 `accounts`; SD-05).
//
// Domain values only: the opening balance is `Money` (BigInt minor units,
// DD-01…DD-03), so the account currency is the currency of [Account.opening]
// and can never disagree with it. Display is the central formatter's job.

import '../money/money.dart';

/// `accounts.kind` (DATA_MODEL §5): cash or bank (SD-05 options).
enum AccountKind {
  cash('cash'),
  bank('bank');

  const AccountKind(this.code);

  /// The stored value.
  final String code;

  /// The kind stored as [code], or `null` when there is none.
  static AccountKind? fromCode(String code) {
    for (final AccountKind k in AccountKind.values) {
      if (k.code == code) {
        return k;
      }
    }
    return null;
  }
}

/// One row of `accounts`.
final class Account {
  const Account({
    required this.id,
    required this.name,
    required this.nameNorm,
    required this.kind,
    required this.opening,
    required this.createdAt,
    required this.updatedAt,
    this.sortOrder = 0,
    this.archivedAt,
    this.deletedAt,
  });

  /// UUIDv7 text (DATA_MODEL §2).
  final String id;

  /// The name as the user typed it, without leading or trailing space.
  final String name;

  /// `normalizeForSearch(name)` (section 3-8, DD-10).
  final String nameNorm;

  /// Cash or bank.
  final AccountKind kind;

  /// Opening balance; its currency is the account currency (DD-04).
  final Money opening;

  /// `sort_order`; registration order breaks ties (§2).
  final int sortOrder;

  /// UTC ISO-8601 instants with milliseconds (DT-A).
  final String createdAt;
  final String updatedAt;

  /// Set when archived or soft-deleted; such an account is not active.
  final String? archivedAt;
  final String? deletedAt;

  /// The account currency.
  Currency get currency => opening.currency;

  /// Not archived and not deleted (SD-01, SD-05).
  bool get isActive => archivedAt == null && deletedAt == null;

  /// This account with a new name, kind or archive time (T-090). The id,
  /// the opening balance (and so the currency), the order and the creation
  /// time never change here.
  Account edited({
    required String updatedAt,
    String? name,
    String? nameNorm,
    AccountKind? kind,
    String? archivedAt,
  }) =>
      Account(
        id: id,
        name: name ?? this.name,
        nameNorm: nameNorm ?? this.nameNorm,
        kind: kind ?? this.kind,
        opening: opening,
        sortOrder: sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt,
        archivedAt: archivedAt ?? this.archivedAt,
        deletedAt: deletedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.name == name &&
      other.nameNorm == nameNorm &&
      other.kind == kind &&
      other.opening == opening &&
      other.sortOrder == sortOrder &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.archivedAt == archivedAt &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(id, name, nameNorm, kind, opening, sortOrder,
      createdAt, updatedAt, archivedAt, deletedAt);

  @override
  String toString() => 'Account($id, ${kind.code}, $opening)';
}

/// Registration order (DATA_MODEL §2): `sort_order`, then `created_at`,
/// then `id`.
int compareRegistrationOrder(Account a, Account b) {
  final int s = a.sortOrder.compareTo(b.sortOrder);
  if (s != 0) {
    return s;
  }
  final int c = a.createdAt.compareTo(b.createdAt);
  return c != 0 ? c : a.id.compareTo(b.id);
}
