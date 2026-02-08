import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

import '../../support/in_memory_sales_category_repository.dart';

void main() {
  group('SalesCategory use cases', () {
    late InMemorySalesCategoryRepository repository;
    late DateTime fixedTime;

    setUp(() {
      repository = InMemorySalesCategoryRepository();
      fixedTime = DateTime.utc(2025, 11, 24, 10);
    });

    test('CreateSalesCategoryUseCase persists category', () async {
      final useCase = CreateSalesCategoryUseCase(
        repository,
        idGenerator: () => 'cat-1',
        clock: () => fixedTime,
      );

      final result = await useCase.execute(
        CreateSalesCategoryCommand(name: '  Food  '),
      );

      expect(result.isSuccess, isTrue);
      final stored = result.data!;
      expect(stored.id, 'cat-1');
      expect(stored.name, 'Food');
      expect(stored.createdAt, fixedTime);
      final fetched = await repository.findById('cat-1');
      expect(fetched, isNotNull);
    });

    test('CreateSalesCategoryUseCase rejects duplicate names', () async {
      final now = fixedTime;
      await repository.seed(
        SalesCategory(
          id: 'existing',
          name: 'Food',
          createdAt: now,
          updatedAt: now,
          isActive: true,
        ),
      );

      final useCase = CreateSalesCategoryUseCase(repository);
      final result = await useCase.execute(
        CreateSalesCategoryCommand(name: 'food'),
      );

      expect(result.isSuccess, isFalse);
      expect(
        result.error,
        contains('already exists'),
      );
    });

    test('UpdateSalesCategoryUseCase updates category', () async {
      final now = fixedTime;
      final existing = SalesCategory(
        id: 'cat-1',
        name: 'Food',
        createdAt: now,
        updatedAt: now,
        isActive: true,
      );
      await repository.seed(existing);
      final useCase = UpdateSalesCategoryUseCase(repository, clock: () => now);

      final result = await useCase.execute(
        UpdateSalesCategoryCommand(
          id: 'cat-1',
          name: 'Beverages',
          description: 'Drinks',
          isActive: false,
        ),
      );

      expect(result.isSuccess, isTrue);
      final updated = result.data!;
      expect(updated.name, 'Beverages');
      expect(updated.description, 'Drinks');
      expect(updated.isActive, isFalse);
    });

    test('ArchiveSalesCategoryUseCase marks inactive', () async {
      final now = fixedTime;
      final existing = SalesCategory(
        id: 'cat-1',
        name: 'Food',
        createdAt: now,
        updatedAt: now,
        isActive: true,
      );
      await repository.seed(existing);
      final useCase = ArchiveSalesCategoryUseCase(repository);

      final result = await useCase.execute('cat-1');

      expect(result.isSuccess, isTrue);
      final fetched = await repository.findById('cat-1');
      expect(fetched!.isActive, isFalse);
    });
  });
}

