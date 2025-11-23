import '../entities/location.dart';
import '../entities/ownership_share.dart';

/// Contract that infrastructure implementations must follow for persisting
/// locations and their ownership breakdown.
///
/// Requirements reference:
/// - `docs/hub/overview/tech_specs.md#52-location-management`
/// - `docs/hub/development/phase-1-mvp.md` (Location Management feature)
abstract class LocationRepository {
  /// Returns locations, optionally including archived ones.
  Future<List<Location>> fetchLocations({bool includeInactive = false});

  /// Loads a single location by its identifier.
  Future<Location?> findById(String id);

  /// Persists a new location and returns the stored version.
  Future<Location> create(Location location);

  /// Persists updates to an existing location.
  Future<Location> update(Location location);

  /// Soft deletes / archives a location.
  Future<void> archive(String id);

  /// Replaces the complete ownership structure for a location.
  Future<void> replaceOwnershipShares(
    String locationId,
    List<OwnershipShare> ownershipShares,
  );

  /// Fetches ownership shares for a given location.
  Future<List<OwnershipShare>> fetchOwnershipShares(String locationId);

  /// Determines if a location name already exists (excluding an optional id).
  Future<bool> nameExists(String name, {String? excludingId});
}

