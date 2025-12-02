/// Domain representation of an owner share for a specific location.
///
/// Requirements reference:
/// - `docs/hub/overview/tech_specs.md#52-location-management`
/// - `docs/hub/development/phase-1-mvp.md` (Location Management section)
class OwnershipShare {
  OwnershipShare({
    required this.id,
    required String locationId,
    required String ownerName,
    required double sharePercentage,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    this.accountOwnerId,
  }) : locationId = locationId.trim(),
       ownerName = ownerName.trim(),
       sharePercentage = sharePercentage {
    _validateId(id);
    _validateLocationId(this.locationId);
    _validateOwnerName(this.ownerName);
    _validateSharePercentage(sharePercentage);
    _validateAccountOwnerId(this.accountOwnerId);
  }

  /// Unique identifier for the ownership share.
  final String id;

  /// Identifier of the location this share belongs to.
  final String locationId;

  /// Human-readable owner name (max 100 characters, non-empty).
  /// This is kept for backward compatibility. When accountOwnerId is set,
  /// the ownerName should match the AccountOwner's name.
  final String ownerName;

  /// Identifier of the AccountOwner entity this share belongs to.
  /// If null, the share uses only the ownerName (legacy mode).
  final String? accountOwnerId;

  /// Percentage value in the inclusive range [0, 100].
  final double sharePercentage;

  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  static const int maxOwnerNameLength = 100;

  OwnershipShare copyWith({
    String? ownerName,
    String? accountOwnerId,
    double? sharePercentage,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return OwnershipShare(
      id: id,
      locationId: locationId,
      ownerName: ownerName ?? this.ownerName,
      accountOwnerId: accountOwnerId ?? this.accountOwnerId,
      sharePercentage: sharePercentage ?? this.sharePercentage,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('OwnershipShare.id cannot be empty');
    }
  }

  static void _validateLocationId(String value) {
    if (value.isEmpty) {
      throw ArgumentError('OwnershipShare.locationId cannot be empty');
    }
  }

  static void _validateOwnerName(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Owner name is required');
    }
    if (value.length > maxOwnerNameLength) {
      throw ArgumentError(
        'Owner name cannot exceed $maxOwnerNameLength characters',
      );
    }
  }

  static void _validateSharePercentage(double value) {
    if (!value.isFinite) {
      throw ArgumentError('Share percentage must be finite');
    }
    if (value < 0 || value > 100) {
      throw ArgumentError('Share percentage must be between 0 and 100');
    }
  }

  static void _validateAccountOwnerId(String? value) {
    if (value != null && value.trim().isEmpty) {
      throw ArgumentError('AccountOwner ID cannot be empty if provided');
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OwnershipShare && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
