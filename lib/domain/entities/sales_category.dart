/// Represents a configurable sales category such as Food, Beverages, or Services.
class SalesCategory {
  SalesCategory({
    required this.id,
    required String name,
    String? description,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  }) : name = name.trim(),
       description = description?.trim() {
    _validateId(id);
    _validateName(this.name);
    _validateDescription(this.description);
  }

  final String id;
  final String name;
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const int maxNameLength = 100;
  static const int maxDescriptionLength = 500;

  SalesCategory copyWith({
    String? name,
    String? description,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SalesCategory(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('SalesCategory.id cannot be empty');
    }
  }

  static void _validateName(String value) {
    if (value.isEmpty) {
      throw ArgumentError('SalesCategory.name cannot be empty');
    }
    if (value.length > maxNameLength) {
      throw ArgumentError(
        'SalesCategory.name cannot exceed $maxNameLength characters',
      );
    }
  }

  static void _validateDescription(String? value) {
    if (value == null || value.isEmpty) {
      return;
    }
    if (value.length > maxDescriptionLength) {
      throw ArgumentError(
        'SalesCategory.description cannot exceed $maxDescriptionLength characters',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SalesCategory &&
          runtimeType == other.runtimeType &&
          other.id == id;

  @override
  int get hashCode => id.hashCode;
}

