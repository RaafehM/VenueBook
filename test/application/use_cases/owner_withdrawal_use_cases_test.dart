import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/owner_withdrawal/owner_withdrawal_use_cases.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';

import '../../support/in_memory_account_owner_repository.dart';
import '../../support/in_memory_owner_withdrawal_repository.dart';

void main() {
  group('OwnerWithdrawal use cases', () {
    late InMemoryAccountOwnerRepository ownerRepository;
    late InMemoryOwnerWithdrawalRepository withdrawalRepository;
    late OwnerWithdrawalValidationService validator;
    late CreateOwnerWithdrawalUseCase createUseCase;
    late UpdateOwnerWithdrawalUseCase updateUseCase;
    late DeleteOwnerWithdrawalUseCase deleteUseCase;
    late GetWithdrawalsByDateRangeUseCase rangeUseCase;
    final now = DateTime.utc(2025, 11, 24);

    setUp(() {
      ownerRepository = InMemoryAccountOwnerRepository();
      withdrawalRepository = InMemoryOwnerWithdrawalRepository();
      validator = OwnerWithdrawalValidationService();
      createUseCase = CreateOwnerWithdrawalUseCase(
        withdrawalRepository,
        ownerRepository,
        validator,
        idGenerator: () => 'wd-1',
        clock: () => now,
      );
      updateUseCase = UpdateOwnerWithdrawalUseCase(
        withdrawalRepository,
        ownerRepository,
        validator,
        clock: () => now,
      );
      deleteUseCase = DeleteOwnerWithdrawalUseCase(withdrawalRepository);
      rangeUseCase = GetWithdrawalsByDateRangeUseCase(withdrawalRepository);
    });

    Future<void> seedOwner({
      required String id,
      required String name,
      bool isActive = true,
    }) async {
      await ownerRepository.seed(
        AccountOwner(
          id: id,
          name: name,
          isActive: isActive,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    OwnerWithdrawalInput buildInput({
      String ownerId = 'owner-1',
      double amount = 300,
    }) {
      return OwnerWithdrawalInput(
        accountOwnerId: ownerId,
        amount: amount,
        purpose: 'Weekly payout',
        withdrawalDate: now,
      );
    }

    test('create fails when owner missing or inactive', () async {
      await seedOwner(id: 'owner-2', name: 'Bob', isActive: false);

      final missing = await createUseCase.execute(
        buildInput(ownerId: 'missing'),
      );
      expect(missing.isSuccess, isFalse);

      final inactive = await createUseCase.execute(
        buildInput(ownerId: 'owner-2'),
      );
      expect(inactive.isSuccess, isFalse);
    });

    test('create and fetch withdrawals by range', () async {
      await seedOwner(id: 'owner-1', name: 'Alice');

      final result = await createUseCase.execute(buildInput());
      expect(result.isSuccess, isTrue);
      final range = await rangeUseCase.execute(
        start: now.subtract(const Duration(days: 1)),
        end: now.add(const Duration(days: 1)),
      );
      expect(range.isSuccess, isTrue);
      expect(range.data!.length, 1);
    });

    test('update and delete withdrawal', () async {
      await seedOwner(id: 'owner-1', name: 'Alice');
      await seedOwner(id: 'owner-2', name: 'Bob');
      final created = await createUseCase.execute(buildInput());
      final update = await updateUseCase.execute(
        withdrawalId: created.data!.id,
        input: buildInput(ownerId: 'owner-2', amount: 450),
      );
      expect(update.isSuccess, isTrue);
      expect(update.data!.accountOwnerId, 'owner-2');

      final deletion = await deleteUseCase.execute(created.data!.id);
      expect(deletion.isSuccess, isTrue);
    });
  });
}
