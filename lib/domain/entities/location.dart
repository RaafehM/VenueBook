import 'ownership_share.dart';

/// Domain entity representing a venue/location managed inside VenueBooks.
///
/// Requirements reference:
/// - `docs/hub/overview/tech_specs.md#52-location-management`
/// - `docs/hub/development/phase-1-mvp.md` (Location Management feature)
class Location {
  Location({
    required this.id,
    required String name,
    String? description,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    required List<OwnershipShare> ownershipShares,
  })  : name = name.trim(),
        description = description?.trim(),
        ownershipShares = List.unmodifiable(ownershipShares) {
    _validateId(id);
    _validateName(this.name);
    _validateDescription(this.description);
    _validateShares(id, this.ownershipShares);
  }

  final String id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final List<OwnershipShare> ownershipShares;

  static const int maxNameLength = 100;
  static const int maxDescriptionLength = 500;
  static const double _shareTolerance = 0.001;

  double get totalOwnershipPercentage => ownershipShares.fold(
        0,
        (value, share) => value + share.sharePercentage,
      );

  Location copyWith({
    String? name,
    String? description,
    DateTime? updatedAt,
    bool? isActive,
    List<OwnershipShare>? ownershipShares,
  }) {
    return Location(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      ownershipShares: ownershipShares ?? this.ownershipShares,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('Location.id cannot be empty');
    }
  }

  static void _validateName(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Location name is required');
    }
    if (value.length > maxNameLength) {
      throw ArgumentError('Location name cannot exceed $maxNameLength chars');
    }
  }

  static void _validateDescription(String? value) {
    if (value == null || value.isEmpty) {
      return;
    }
    if (value.length > maxDescriptionLength) {
      throw ArgumentError(
        'Location description cannot exceed $maxDescriptionLength chars',
      );
    }
  }

  static void _validateShares(
    String locationId,
    List<OwnershipShare> shares,
  ) {
    if (shares.isEmpty) {
      throw ArgumentError('At least one ownership share is required');
    }

    var total = 0.0;
    for (final share in shares) {
      if (share.locationId != locationId) {
        throw ArgumentError(
          'Ownership share ${share.id} belongs to ${share.locationId} '
          'but was provided for location $locationId',
        );
      }
      total += share.sharePercentage;
    }

    if ((total - 100).abs() > _shareTolerance) {
      throw ArgumentError(
        'Ownership shares must total 100%. Actual: ${total.toStringAsFixed(2)}',
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Location && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

