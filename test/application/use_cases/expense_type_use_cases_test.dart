import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/expense_type/expense_type_use_cases.dart';
import 'package:venuebook/domain/entities/expense_type.dart';

import '../../support/in_memory_expense_type_repository.dart';

void main() {
  group('ExpenseType use cases', () {
    late InMemoryExpenseTypeRepository repository;
    late DateTime fixedTime;

    setUp(() {
      repository = InMemoryExpenseTypeRepository();
      fixedTime = DateTime.utc(2025, 11, 24, 12);
    });

    test('CreateExpenseTypeUseCase stores trimmed type', () async {
      final useCase = CreateExpenseTypeUseCase(
        repository,
        idGenerator: () => 'type-1',
        clock: () => fixedTime,
      );

      final result = await useCase.execute(
        CreateExpenseTypeCommand(name: '  Utilities '),
      );

      expect(result.isSuccess, isTrue);
      final stored = await repository.findById('type-1');
      expect(stored, isNotNull);
      expect(stored!.name, 'Utilities');
    });

    test('CreateExpenseTypeUseCase prevents duplicates', () async {
      final now = fixedTime;
      await repository.seed(
        ExpenseType(
          id: 'type-1',
          name: 'Utilities',
          createdAt: now,
          updatedAt: now,
          isActive: true,
        ),
      );
      final useCase = CreateExpenseTypeUseCase(repository);

      final result = await useCase.execute(
        CreateExpenseTypeCommand(name: 'utilities'),
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('already exists'));
    });

    test('UpdateExpenseTypeUseCase updates name and status', () async {
      final now = fixedTime;
      final existing = ExpenseType(
        id: 'type-1',
        name: 'Utilities',
        createdAt: now,
        updatedAt: now,
        isActive: true,
      );
      await repository.seed(existing);
      final useCase = UpdateExpenseTypeUseCase(repository, clock: () => now);

      final result = await useCase.execute(
        UpdateExpenseTypeCommand(
          id: 'type-1',
          name: 'Maintenance',
          isActive: false,
        ),
      );

      expect(result.isSuccess, isTrue);
      final updated = result.data!;
      expect(updated.name, 'Maintenance');
      expect(updated.isActive, isFalse);
    });

    test('ArchiveExpenseTypeUseCase marks inactive', () async {
      final now = fixedTime;
      final existing = ExpenseType(
        id: 'type-1',
        name: 'Utilities',
        createdAt: now,
        updatedAt: now,
        isActive: true,
      );
      await repository.seed(existing);
      final useCase = ArchiveExpenseTypeUseCase(repository);

      final result = await useCase.execute('type-1');

      expect(result.isSuccess, isTrue);
      final fetched = await repository.findById('type-1');
      expect(fetched!.isActive, isFalse);
    });
  });
}

