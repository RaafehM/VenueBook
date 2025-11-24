/// Domain entity representing an account owner who can record withdrawals.
///
/// Requirements reference:
/// - `docs/hub/overview/tech_specs.md#55-account-owner-management`
/// - `docs/hub/development/phase-1-mvp.md` (Account owner management feature)
class AccountOwner {
  AccountOwner({
    required this.id,
    required String name,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  }) : name = name.trim() {
    _validateId(id);
    _validateName(this.name);
  }

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  static const int maxNameLength = 100;

  AccountOwner copyWith({String? name, DateTime? updatedAt, bool? isActive}) {
    return AccountOwner(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('AccountOwner.id cannot be empty');
    }
  }

  static void _validateName(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Account owner name is required.');
    }
    if (value.length > maxNameLength) {
      throw ArgumentError(
        'Account owner name cannot exceed $maxNameLength characters.',
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AccountOwner && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
