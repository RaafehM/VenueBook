import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/domain/entities/sale.dart';

import '../../support/in_memory_sale_repository.dart';

void main() {
  group('Sale use cases', () {
    late InMemorySaleRepository repository;
    late SaleValidationService validator;
    late DateTime now;

    setUp(() {
      repository = InMemorySaleRepository();
      validator = SaleValidationService();
      now = DateTime.utc(2025, 11, 24);
    });

    SaleInput buildInput({
      String locationId = 'loc-1',
      double amount = 1500,
      DateTime? date,
      String? notes = 'Weekend sales',
    }) {
      return SaleInput(
        locationId: locationId,
        amount: amount,
        transactionDate: date ?? now,
        notes: notes,
      );
    }

    test('CreateSaleUseCase validates and stores sale', () async {
      final useCase = CreateSaleUseCase(
        repository,
        validator,
        idGenerator: () => 'sale-1',
        clock: () => now,
      );

      final result = await useCase.execute(buildInput());

      expect(result.isSuccess, isTrue);
      final stored = await repository.findById('sale-1');
      expect(stored, isNotNull);
      expect(stored!.amount, 1500);
    });

    test('UpdateSaleUseCase updates existing sale', () async {
      final create = CreateSaleUseCase(
        repository,
        validator,
        idGenerator: () => 'sale-1',
        clock: () => now,
      );
      await create.execute(buildInput());

      final updateUseCase = UpdateSaleUseCase(
        repository,
        validator,
        clock: () => now.add(const Duration(days: 1)),
      );
      final result = await updateUseCase.execute(
        saleId: 'sale-1',
        input: buildInput(amount: 2000),
      );

      expect(result.isSuccess, isTrue);
      expect((await repository.findById('sale-1'))!.amount, 2000);
    });

    test('DeleteSaleUseCase removes sale', () async {
      await CreateSaleUseCase(
        repository,
        validator,
        idGenerator: () => 'sale-1',
        clock: () => now,
      ).execute(buildInput());

      final deleteUseCase = DeleteSaleUseCase(repository);
      final result = await deleteUseCase.execute('sale-1');

      expect(result.isSuccess, isTrue);
      expect(await repository.findById('sale-1'), isNull);
    });

    test('GetSalesByDateRangeUseCase enforces date order', () async {
      final useCase = GetSalesByDateRangeUseCase(repository);
      final result = await useCase.execute(
        start: now,
        end: now.subtract(const Duration(days: 1)),
      );

      expect(result.isSuccess, isFalse);
    });

    test('Validation catches invalid amount/location', () {
      final input = SaleInput(locationId: '', amount: -5, transactionDate: now);
      final result = validator.validate(input);
      expect(result.isSuccess, isFalse);
    });
  });
}
