import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

void main() {
  group('Location use cases', () {
    late InMemoryLocationRepository repository;
    late DateTime fixedTime;

    setUp(() {
      repository = InMemoryLocationRepository();
      fixedTime = DateTime.utc(2025, 11, 24, 10);
    });

    test(
      'CreateLocationUseCase persists new location with generated ids',
      () async {
        final useCase = CreateLocationUseCase(
          repository,
          clock: () => fixedTime,
          idGenerator: _idGenerator(['loc-1', 'share-1', 'share-2']),
        );

        final result = await useCase.execute(
          CreateLocationCommand(
            name: '  Downtown ',
            description: ' HQ ',
            ownershipShares: [
              OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
              OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
            ],
          ),
        );

        expect(result.isSuccess, isTrue);
        final stored = result.data!;
        expect(stored.id, 'loc-1');
        expect(stored.name, 'Downtown');
        expect(stored.description, 'HQ');
        expect(stored.ownershipShares.length, 2);
        expect(stored.ownershipShares.first.id, 'share-1');
      },
    );

    test('CreateLocationUseCase prevents duplicate names', () async {
      final useCase = CreateLocationUseCase(
        repository,
        clock: () => fixedTime,
        idGenerator: _idGenerator(['loc-1', 'share-1', 'share-2']),
      );

      await useCase.execute(
        CreateLocationCommand(
          name: 'Cafe',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
          ],
        ),
      );

      final duplicateResult = await useCase.execute(
        CreateLocationCommand(
          name: 'Cafe',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
          ],
        ),
      );

      expect(duplicateResult.isSuccess, isFalse);
      expect(duplicateResult.error, contains('already exists'));
    });

    test('UpdateLocationUseCase replaces data and shares', () async {
      final createUseCase = CreateLocationUseCase(
        repository,
        clock: () => fixedTime,
        idGenerator: _idGenerator(['loc-1', 'share-1', 'share-2']),
      );
      await createUseCase.execute(
        CreateLocationCommand(
          name: 'Cafe',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
          ],
        ),
      );

      final updateUseCase = UpdateLocationUseCase(
        repository,
        clock: () => fixedTime.add(const Duration(days: 1)),
        idGenerator: _idGenerator(['share-3', 'share-4']),
      );

      final result = await updateUseCase.execute(
        UpdateLocationCommand(
          id: 'loc-1',
          name: 'Cafe Updated',
          description: 'New desc',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner C', sharePercentage: 70),
            OwnershipShareInput(ownerName: 'Owner D', sharePercentage: 30),
          ],
          isActive: false,
        ),
      );

      expect(result.isSuccess, isTrue);
      final stored = await repository.findById('loc-1');
      expect(stored!.name, 'Cafe Updated');
      expect(stored.isActive, isFalse);
      expect(stored.ownershipShares.first.ownerName, 'Owner C');
      expect(stored.ownershipShares.first.sharePercentage, 70);
    });

    test('UpdateLocationUseCase fails when location missing', () async {
      final updateUseCase = UpdateLocationUseCase(
        repository,
        clock: () => fixedTime,
        idGenerator: _idGenerator(['share-1', 'share-2']),
      );

      final result = await updateUseCase.execute(
        UpdateLocationCommand(
          id: 'does-not-exist',
          name: 'Name',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
          ],
        ),
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('not found'));
    });

    test('DeleteLocationUseCase archives existing location', () async {
      final createUseCase = CreateLocationUseCase(
        repository,
        clock: () => fixedTime,
        idGenerator: _idGenerator(['loc-1', 'share-1', 'share-2']),
      );
      await createUseCase.execute(
        CreateLocationCommand(
          name: 'Cafe',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
          ],
        ),
      );

      final deleteUseCase = DeleteLocationUseCase(repository);
      final result = await deleteUseCase.execute('loc-1');
      expect(result.isSuccess, isTrue);

      final activeOnly = await repository.fetchLocations();
      expect(activeOnly, isEmpty);

      final includeInactive = await repository.fetchLocations(
        includeInactive: true,
      );
      expect(includeInactive.single.isActive, isFalse);
    });

    test('GetLocationsUseCase surfaces repository data', () async {
      final createUseCase = CreateLocationUseCase(
        repository,
        clock: () => fixedTime,
        idGenerator: _idGenerator([
          'loc-1',
          'share-1',
          'share-2',
          'loc-2',
          'share-3',
          'share-4',
        ]),
      );
      await createUseCase.execute(
        CreateLocationCommand(
          name: 'Cafe One',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
          ],
        ),
      );
      await createUseCase.execute(
        CreateLocationCommand(
          name: 'Cafe Two',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner C', sharePercentage: 50),
            OwnershipShareInput(ownerName: 'Owner D', sharePercentage: 50),
          ],
        ),
      );
      await DeleteLocationUseCase(repository).execute('loc-1');

      final getUseCase = GetLocationsUseCase(repository);
      final active = await getUseCase.execute();
      expect(active.data!.length, 1);

      final all = await getUseCase.execute(includeInactive: true);
      expect(all.data!.length, 2);
    });

    test('ValidateOwnershipSharesUseCase ensures totals equal 100%', () {
      final useCase = ValidateOwnershipSharesUseCase();

      final invalid = useCase.execute([
        OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 50),
        OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 25),
      ]);
      expect(invalid.isSuccess, isFalse);
      expect(invalid.error, contains('100%'));

      final valid = useCase.execute([
        OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60),
        OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40),
      ]);
      expect(valid.isSuccess, isTrue);
    });
  });
}

_IdGenerator _idGenerator(List<String> ids) {
  final iterator = ids.iterator;
  return () {
    if (!iterator.moveNext()) {
      throw StateError('No more ids in generator');
    }
    return iterator.current;
  };
}

typedef _IdGenerator = String Function();

class InMemoryLocationRepository implements LocationRepository {
  final _locations = <String, Location>{};

  @override
  Future<Location> create(Location location) async {
    _locations[location.id] = location;
    return location;
  }

  @override
  Future<Location> update(Location location) async {
    final existing = _locations[location.id];
    if (existing == null) {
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
    final locations = _locations.values.where((loc) {
      if (includeInactive) {
        return true;
      }
      return loc.isActive;
    }).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return locations;
  }

  @override
  Future<Location?> findById(String id) async {
    return _locations[id];
  }

  @override
  Future<List<OwnershipShare>> fetchOwnershipShares(String locationId) async {
    return _locations[locationId]?.ownershipShares ?? const <OwnershipShare>[];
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
    return _locations.values.any((loc) {
      if (excludingId != null && loc.id == excludingId) {
        return false;
      }
      return loc.name.toLowerCase() == lower;
    });
  }
}
