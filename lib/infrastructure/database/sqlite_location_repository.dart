import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

const String _locationsTable = 'locations';
const String _ownershipSharesTable = 'ownership_shares';

/// SQLite-backed implementation of the [LocationRepository] contract.
///
/// This wires the domain layer to the infrastructure/database layer following
/// the schema documented in `docs/hub/overview/tech_specs.md#4-data-models`.
class SqliteLocationRepository implements LocationRepository {
  SqliteLocationRepository(Database database) : _database = database;

  final Database _database;

  @override
  Future<List<Location>> fetchLocations({bool includeInactive = false}) async {
    final rows = await _database.query(
      _locationsTable,
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'created_at ASC',
    );

    if (rows.isEmpty) {
      return const [];
    }

    return _hydrateLocations(rows);
  }

  @override
  Future<Location?> findById(String id) async {
    final rows = await _database.query(
      _locationsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    final locations = await _hydrateLocations(rows);
    return locations.first;
  }

  @override
  Future<Location> create(Location location) async {
    await _database.transaction((txn) async {
      await txn.insert(
        _locationsTable,
        _locationToRow(location),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await _insertOwnershipShares(txn, location.ownershipShares);
    });

    return location;
  }

  @override
  Future<Location> update(Location location) async {
    final updated = await _database.update(
      _locationsTable,
      _locationToRow(location),
      where: 'id = ?',
      whereArgs: [location.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    if (updated == 0) {
      throw StateError('Location ${location.id} was not found');
    }

    return location;
  }

  @override
  Future<void> archive(String id) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.update(
      _locationsTable,
      {'is_active': 0, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> replaceOwnershipShares(
    String locationId,
    List<OwnershipShare> ownershipShares,
  ) async {
    if (ownershipShares.isEmpty) {
      throw ArgumentError('Ownership shares cannot be empty');
    }

    await _database.transaction((txn) async {
      await txn.delete(
        _ownershipSharesTable,
        where: 'location_id = ?',
        whereArgs: [locationId],
      );
      await _insertOwnershipShares(txn, ownershipShares);
    });
  }

  @override
  Future<List<OwnershipShare>> fetchOwnershipShares(String locationId) async {
    final rows = await _database.query(
      _ownershipSharesTable,
      where: 'location_id = ?',
      whereArgs: [locationId],
      orderBy: 'created_at ASC',
    );

    return rows.map(_mapShare).toList(growable: false);
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final buffer = StringBuffer('SELECT COUNT(*) FROM $_locationsTable ')
      ..write('WHERE lower(name) = lower(?)');
    final args = <Object?>[name];

    if (excludingId != null) {
      buffer.write(' AND id != ?');
      args.add(excludingId);
    }

    final count = Sqflite.firstIntValue(
      await _database.rawQuery(buffer.toString(), args),
    );

    return (count ?? 0) > 0;
  }

  Future<List<Location>> _hydrateLocations(
    List<Map<String, Object?>> locationRows,
  ) async {
    final ids = locationRows.map((row) => row['id'] as String).toList();
    final shareLookup = await _sharesByLocationIds(ids);

    return locationRows
        .map((row) {
          final locationId = row['id'] as String;
          final shares = shareLookup[locationId];
          if (shares == null || shares.isEmpty) {
            throw StateError(
              'Location $locationId is missing ownership shares in the database',
            );
          }
          return _mapLocation(row, shares);
        })
        .toList(growable: false);
  }

  Future<Map<String, List<OwnershipShare>>> _sharesByLocationIds(
    List<String> locationIds,
  ) async {
    if (locationIds.isEmpty) {
      return {};
    }

    final placeholders = List.filled(locationIds.length, '?').join(', ');
    final rows = await _database.query(
      _ownershipSharesTable,
      where: 'location_id IN ($placeholders)',
      whereArgs: locationIds,
      orderBy: 'created_at ASC',
    );

    final map = <String, List<OwnershipShare>>{};
    for (final row in rows) {
      final share = _mapShare(row);
      map.putIfAbsent(share.locationId, () => []).add(share);
    }
    return map;
  }

  Future<void> _insertOwnershipShares(
    DatabaseExecutor executor,
    List<OwnershipShare> shares,
  ) async {
    for (final share in shares) {
      await executor.insert(
        _ownershipSharesTable,
        _shareToRow(share),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    }
  }

  Location _mapLocation(Map<String, Object?> row, List<OwnershipShare> shares) {
    return Location(
      id: row['id'] as String,
      name: row['name'] as String,
      description: row['description'] as String?,
      createdAt: _parseDate(row['created_at']),
      updatedAt: _parseDate(row['updated_at']),
      isActive: _readBool(row['is_active']),
      ownershipShares: shares,
    );
  }

  OwnershipShare _mapShare(Map<String, Object?> row) {
    final accountOwnerId = row['account_owner_id'] as String?;
    if (accountOwnerId == null || accountOwnerId.trim().isEmpty) {
      throw StateError(
        'Ownership share ${row['id']} is missing required accountOwnerId. '
        'Please update the location to select an owner for all shares.',
      );
    }
    return OwnershipShare(
      id: row['id'] as String,
      locationId: row['location_id'] as String,
      ownerName: row['owner_name'] as String,
      sharePercentage: (row['share_percentage'] as num).toDouble(),
      createdAt: _parseDate(row['created_at']),
      updatedAt: _parseDate(row['updated_at']),
      isActive: _readBool(row['is_active']),
      accountOwnerId: accountOwnerId,
    );
  }

  Map<String, Object?> _locationToRow(Location location) {
    return {
      'id': location.id,
      'name': location.name,
      'description': location.description,
      'created_at': location.createdAt.toUtc().toIso8601String(),
      'updated_at': location.updatedAt.toUtc().toIso8601String(),
      'is_active': location.isActive ? 1 : 0,
    };
  }

  Map<String, Object?> _shareToRow(OwnershipShare share) {
    return {
      'id': share.id,
      'location_id': share.locationId,
      'owner_name': share.ownerName,
      'account_owner_id': share.accountOwnerId,
      'share_percentage': share.sharePercentage,
      'created_at': share.createdAt.toUtc().toIso8601String(),
      'updated_at': share.updatedAt.toUtc().toIso8601String(),
      'is_active': share.isActive ? 1 : 0,
    };
  }

  DateTime _parseDate(Object? value) {
    if (value == null) {
      throw StateError('Date column cannot be null');
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true).toUtc();
    }
    if (value is String) {
      return DateTime.parse(value);
    }
    throw StateError('Unsupported date data type ${value.runtimeType}');
  }

  bool _readBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return false;
  }
}
