import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import '../../support/in_memory_location_repository.dart';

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
              OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
              OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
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
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
          ],
        ),
      );

      final duplicateResult = await useCase.execute(
        CreateLocationCommand(
          name: 'Cafe',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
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
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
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
            OwnershipShareInput(ownerName: 'Owner C', sharePercentage: 70, accountOwnerId: 'owner-c'),
            OwnershipShareInput(ownerName: 'Owner D', sharePercentage: 30, accountOwnerId: 'owner-d'),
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
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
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
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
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
            OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
            OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
          ],
        ),
      );
      await createUseCase.execute(
        CreateLocationCommand(
          name: 'Cafe Two',
          ownershipShares: [
            OwnershipShareInput(ownerName: 'Owner C', sharePercentage: 50, accountOwnerId: 'owner-c'),
            OwnershipShareInput(ownerName: 'Owner D', sharePercentage: 50, accountOwnerId: 'owner-d'),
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
        OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 50, accountOwnerId: 'owner-a'),
        OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 25, accountOwnerId: 'owner-b'),
      ]);
      expect(invalid.isSuccess, isFalse);
      expect(invalid.error, contains('100%'));

      final valid = useCase.execute([
        OwnershipShareInput(ownerName: 'Owner A', sharePercentage: 60, accountOwnerId: 'owner-a'),
        OwnershipShareInput(ownerName: 'Owner B', sharePercentage: 40, accountOwnerId: 'owner-b'),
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
