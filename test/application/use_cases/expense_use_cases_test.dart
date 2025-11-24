import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';

import '../../support/in_memory_expense_repository.dart';

void main() {
  group('Expense use cases', () {
    late InMemoryExpenseRepository repository;
    late ExpenseValidationService validator;
    late DateTime now;

    setUp(() {
      repository = InMemoryExpenseRepository();
      validator = ExpenseValidationService();
      now = DateTime.utc(2025, 11, 24);
    });

    ExpenseInput buildInput({
      String locationId = 'loc-1',
      String expenseTypeId = 'type-salary',
      double amount = 750,
      DateTime? date,
      String description = 'Weekly payroll',
    }) {
      return ExpenseInput(
        locationId: locationId,
        expenseTypeId: expenseTypeId,
        amount: amount,
        transactionDate: date ?? now,
        description: description,
      );
    }

    Future<void> seedExpense({String id = 'expense-1', double amount = 500}) {
      final expense = Expense(
        id: id,
        locationId: 'loc-1',
        expenseTypeId: 'type-salary',
        amount: amount,
        description: 'Seed',
        transactionDate: now,
        createdAt: now,
        updatedAt: now,
      );
      return repository.seed(expense);
    }

    test('CreateExpenseUseCase validates and persists', () async {
      final useCase = CreateExpenseUseCase(
        repository,
        validator,
        idGenerator: () => 'expense-1',
        clock: () => now,
      );

      final result = await useCase.execute(buildInput());

      expect(result.isSuccess, isTrue);
      final stored = await repository.findById('expense-1');
      expect(stored, isNotNull);
      expect(stored!.amount, 750);
    });

    test('UpdateExpenseUseCase mutates existing expense', () async {
      await seedExpense();
      final updateUseCase = UpdateExpenseUseCase(
        repository,
        validator,
        clock: () => now.add(const Duration(days: 1)),
      );

      final result = await updateUseCase.execute(
        expenseId: 'expense-1',
        input: buildInput(amount: 900, description: 'Updated'),
      );

      expect(result.isSuccess, isTrue);
      expect((await repository.findById('expense-1'))!.amount, 900);
    });

    test('DeleteExpenseUseCase removes expense', () async {
      await seedExpense();
      final deleteUseCase = DeleteExpenseUseCase(repository);

      final result = await deleteUseCase.execute('expense-1');

      expect(result.isSuccess, isTrue);
      expect(await repository.findById('expense-1'), isNull);
    });

    test('GetExpensesByDateRangeUseCase enforces date order', () async {
      final useCase = GetExpensesByDateRangeUseCase(repository);
      final result = await useCase.execute(
        start: now,
        end: now.subtract(const Duration(days: 1)),
      );

      expect(result.isSuccess, isFalse);
    });

    test('GetExpensesByTypeUseCase validates type id', () async {
      final useCase = GetExpensesByTypeUseCase(repository);
      final result = await useCase.execute('  ');
      expect(result.isSuccess, isFalse);
    });

    test('Validation catches missing fields', () {
      final input = ExpenseInput(
        locationId: '',
        expenseTypeId: '',
        amount: -10,
        transactionDate: now,
        description: '',
      );
      final result = validator.validate(input);
      expect(result.isSuccess, isFalse);
    });
  });
}
