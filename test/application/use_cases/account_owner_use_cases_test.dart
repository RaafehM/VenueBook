import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/account_owner/account_owner_use_cases.dart';
import 'package:venuebook/domain/entities/account_owner.dart';

import '../../support/in_memory_account_owner_repository.dart';

void main() {
  group('AccountOwner use cases', () {
    late InMemoryAccountOwnerRepository repository;
    late CreateAccountOwnerUseCase createUseCase;
    late UpdateAccountOwnerUseCase updateUseCase;
    late ArchiveAccountOwnerUseCase archiveUseCase;
    late GetAccountOwnersUseCase getUseCase;
    final now = DateTime.utc(2025, 11, 24);

    setUp(() {
      repository = InMemoryAccountOwnerRepository();
      createUseCase = CreateAccountOwnerUseCase(
        repository,
        idGenerator: () => 'owner-1',
        clock: () => now,
      );
      updateUseCase = UpdateAccountOwnerUseCase(repository, clock: () => now);
      archiveUseCase = ArchiveAccountOwnerUseCase(repository);
      getUseCase = GetAccountOwnersUseCase(repository);
    });

    test('create owner succeeds with valid data', () async {
      final result = await createUseCase.execute(
        CreateAccountOwnerCommand(name: 'Alice'),
      );

      expect(result.isSuccess, isTrue);
      expect(result.data!.name, 'Alice');
      final owners = await getUseCase.execute();
      expect(owners.data!.length, 1);
    });

    test('create owner fails when name duplicated', () async {
      await repository.seed(
        AccountOwner(
          id: 'owner-1',
          name: 'Alice',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final result = await createUseCase.execute(
        CreateAccountOwnerCommand(name: 'Alice'),
      );

      expect(result, isA<UseCaseResult<AccountOwner>>());
      expect(result.isSuccess, isFalse);
    });

    test('update owner enforces uniqueness and status change', () async {
      await repository.seed(
        AccountOwner(
          id: 'owner-1',
          name: 'Alice',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repository.seed(
        AccountOwner(
          id: 'owner-2',
          name: 'Bob',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final duplicate = await updateUseCase.execute(
        UpdateAccountOwnerCommand(id: 'owner-1', name: 'Bob', isActive: true),
      );
      expect(duplicate.isSuccess, isFalse);

      final update = await updateUseCase.execute(
        UpdateAccountOwnerCommand(
          id: 'owner-1',
          name: 'Alice Updated',
          isActive: false,
        ),
      );
      expect(update.isSuccess, isTrue);
      expect(update.data!.isActive, isFalse);
    });

    test('archive owner marks them inactive', () async {
      await repository.seed(
        AccountOwner(
          id: 'owner-1',
          name: 'Alice',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final result = await archiveUseCase.execute('owner-1');
      expect(result.isSuccess, isTrue);
      final owners = await repository.fetchOwners(includeInactive: true);
      expect(owners.first.isActive, isFalse);
    });
  });
}
