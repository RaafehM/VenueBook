import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

/// Simple in-memory [LocationRepository] used for unit/widget tests.
class InMemoryLocationRepository implements LocationRepository {
  final Map<String, Location> _locations = {};

  Future<void> seed(Location location) async {
    _locations[location.id] = location;
  }

  @override
  Future<Location> create(Location location) async {
    _locations[location.id] = location;
    return location;
  }

  @override
  Future<Location> update(Location location) async {
    if (!_locations.containsKey(location.id)) {
      throw StateError('Location not found');
    }
    _locations[location.id] = location;
    return location;
  }

  @override
  Future<void> archive(String id) async {
    final existing = _locations[id];
    if (existing == null) {
      return;
    }
    _locations[id] = existing.copyWith(isActive: false);
  }

  @override
  Future<List<Location>> fetchLocations({bool includeInactive = false}) async {
    return _locations.values
        .where((location) => includeInactive || location.isActive)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<Location?> findById(String id) async {
    return _locations[id];
  }

  @override
  Future<List<OwnershipShare>> fetchOwnershipShares(String locationId) async {
    return _locations[locationId]?.ownershipShares ?? const [];
  }

  @override
  Future<void> replaceOwnershipShares(
    String locationId,
    List<OwnershipShare> ownershipShares,
  ) async {
    final existing = _locations[locationId];
    if (existing == null) {
      throw StateError('Location not found');
    }
    _locations[locationId] = existing.copyWith(
      ownershipShares: ownershipShares,
    );
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final lower = name.toLowerCase();
    return _locations.values.any((location) {
      if (excludingId != null && location.id == excludingId) {
        return false;
      }
      return location.name.toLowerCase() == lower;
    });
  }
}
