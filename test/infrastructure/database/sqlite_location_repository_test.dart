import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/infrastructure/database/sqlite_location_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteLocationRepository repository;

  final baseTime = DateTime.utc(2025, 11, 23);

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE account_owners (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1
            );
          ''');
          await db.execute('''
            CREATE TABLE locations (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1
            );
          ''');
          await db.execute('''
            CREATE TABLE ownership_shares (
              id TEXT PRIMARY KEY,
              location_id TEXT NOT NULL,
              owner_name TEXT NOT NULL,
              account_owner_id TEXT,
              share_percentage REAL NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1,
              FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
              FOREIGN KEY (account_owner_id) REFERENCES account_owners(id),
              CHECK (share_percentage >= 0 AND share_percentage <= 100)
            );
          ''');
        },
      ),
    );

    repository = SqliteLocationRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  OwnershipShare buildShare({
    required String locationId,
    required String id,
    required double percentage,
    String ownerName = 'Owner',
    String accountOwnerId = 'owner-1',
    DateTime? createdAt,
    DateTime? updatedAt,
    bool isActive = true,
  }) {
    return OwnershipShare(
      id: id,
      locationId: locationId,
      ownerName: ownerName,
      sharePercentage: percentage,
      createdAt: createdAt ?? baseTime,
      updatedAt: updatedAt ?? baseTime,
      isActive: isActive,
      accountOwnerId: accountOwnerId,
    );
  }

  Location buildLocation({
    String id = 'loc-1',
    String name = 'Café Downtown',
    String? description = 'Main branch',
    bool isActive = true,
    List<OwnershipShare>? shares,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final resolvedShares =
        shares ??
        [
          buildShare(
            locationId: id,
            id: '${id}_share1',
            percentage: 60,
            ownerName: 'Owner A',
            accountOwnerId: 'owner-a',
          ),
          buildShare(
            locationId: id,
            id: '${id}_share2',
            percentage: 40,
            ownerName: 'Owner B',
            accountOwnerId: 'owner-b',
          ),
        ];

    return Location(
      id: id,
      name: name,
      description: description,
      createdAt: createdAt ?? baseTime,
      updatedAt: updatedAt ?? baseTime,
      isActive: isActive,
      ownershipShares: resolvedShares,
    );
  }

  Future<void> seedAccountOwner({
    String id = 'owner-1',
    String name = 'Owner',
  }) async {
    await database.insert(
      'account_owners',
      {
        'id': id,
        'name': name,
        'created_at': baseTime.toIso8601String(),
        'updated_at': baseTime.toIso8601String(),
        'is_active': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> seedLocation(Location location) async {
    // Create account owners for all shares first
    final ownerIds = location.ownershipShares
        .map((share) => share.accountOwnerId)
        .toSet();
    for (final ownerId in ownerIds) {
      final share = location.ownershipShares
          .firstWhere((s) => s.accountOwnerId == ownerId);
      await seedAccountOwner(id: ownerId, name: share.ownerName);
    }
    await repository.create(location);
  }

  group('SqliteLocationRepository', () {
    test('create + findById round-trips data with ownership shares', () async {
      final location = buildLocation();

      await seedLocation(location);
      final stored = await repository.findById(location.id);

      expect(stored, isNotNull);
      expect(stored!.name, equals(location.name));
      expect(stored.description, equals(location.description));
      expect(
        stored.ownershipShares.length,
        equals(location.ownershipShares.length),
      );
    });

    test('fetchLocations respects includeInactive flag', () async {
      final active = buildLocation(id: 'loc-active', name: 'Active');
      final inactive = buildLocation(
        id: 'loc-inactive',
        name: 'Inactive',
        isActive: false,
      );

      await seedLocation(active);
      await seedLocation(inactive);

      final visible = await repository.fetchLocations();
      expect(visible.length, 1);
      expect(visible.first.id, 'loc-active');

      final all = await repository.fetchLocations(includeInactive: true);
      expect(all.length, 2);
      expect(
        all.any((loc) => loc.id == 'loc-inactive' && loc.isActive == false),
        isTrue,
      );
    });

    test('update persists new name/description/isActive values', () async {
      final location = buildLocation();
      await seedLocation(location);

      final updated = location.copyWith(
        name: 'Updated Name',
        description: 'Different description',
        isActive: false,
        updatedAt: baseTime.add(const Duration(days: 1)),
      );

      await repository.update(updated);

      final stored = await repository.findById(location.id);
      expect(stored, isNotNull);
      expect(stored!.name, 'Updated Name');
      expect(stored.description, 'Different description');
      expect(stored.isActive, isFalse);
    });

    test('replaceOwnershipShares swaps previous shares atomically', () async {
      final location = buildLocation();
      await seedLocation(location);

      // Create account owners for new shares
      await seedAccountOwner(id: 'owner-c', name: 'Owner C');
      await seedAccountOwner(id: 'owner-d', name: 'Owner D');

      final newShares = [
        buildShare(
          locationId: location.id,
          id: 'share-new-1',
          percentage: 70,
          ownerName: 'Owner C',
          accountOwnerId: 'owner-c',
        ),
        buildShare(
          locationId: location.id,
          id: 'share-new-2',
          percentage: 30,
          ownerName: 'Owner D',
          accountOwnerId: 'owner-d',
        ),
      ];

      await repository.replaceOwnershipShares(location.id, newShares);

      final shares = await repository.fetchOwnershipShares(location.id);
      expect(shares.length, 2);
      expect(shares.first.ownerName, 'Owner C');
      expect(shares.first.sharePercentage, 70);
    });

    test('archive hides locations from default queries', () async {
      final location = buildLocation();
      await seedLocation(location);

      await repository.archive(location.id);

      final activeOnly = await repository.fetchLocations();
      expect(activeOnly, isEmpty);

      final withInactive = await repository.fetchLocations(
        includeInactive: true,
      );
      expect(withInactive.single.id, location.id);
      expect(withInactive.single.isActive, isFalse);
    });

    test('nameExists respects optional excludingId filter', () async {
      final locA = buildLocation(id: 'loc-1', name: 'Same Name');
      final locB = buildLocation(id: 'loc-2', name: 'Same Name');

      await seedLocation(locA);
      expect(await repository.nameExists('Same Name'), isTrue);
      expect(
        await repository.nameExists('Same Name', excludingId: 'loc-1'),
        isFalse,
      );

      await seedLocation(locB);
      expect(
        await repository.nameExists('Same Name', excludingId: 'loc-1'),
        isTrue,
      );
    });

    test(
      'fetchOwnershipShares returns persisted rows ordered by creation',
      () async {
        final location = buildLocation();
        await seedLocation(location);

        final shares = await repository.fetchOwnershipShares(location.id);
        expect(shares, isNotEmpty);
        expect(
          shares.first.ownerName,
          equals(location.ownershipShares.first.ownerName),
        );
      },
    );
  });
}
