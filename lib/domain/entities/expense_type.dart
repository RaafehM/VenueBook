/// Represents a configurable expense type/category such as Salary or Rent.
class ExpenseType {
  ExpenseType({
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
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const int maxNameLength = 100;

  ExpenseType copyWith({
    String? name,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ExpenseType(
      id: id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('ExpenseType.id cannot be empty');
    }
  }

  static void _validateName(String value) {
    if (value.isEmpty) {
      throw ArgumentError('ExpenseType.name cannot be empty');
    }
    if (value.length > maxNameLength) {
      throw ArgumentError(
        'ExpenseType.name cannot exceed $maxNameLength characters',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExpenseType &&
          runtimeType == other.runtimeType &&
          other.id == id;

  @override
  int get hashCode => id.hashCode;
}
