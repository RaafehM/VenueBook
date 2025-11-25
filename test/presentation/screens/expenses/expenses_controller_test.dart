import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_controller.dart';
import 'package:venuebook/presentation/shared/sort_direction.dart';

import '../../../support/in_memory_attachment_repository.dart';
import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_expense_type_repository.dart';
import '../../../support/in_memory_location_repository.dart';

void main() {
  Expense _buildExpense({
    required String id,
    required DateTime transactionDate,
  }) {
    final now = DateTime.now().toUtc();
    return Expense(
      id: id,
      locationId: 'loc-1',
      expenseTypeId: 'type-1',
      amount: 50,
      description: 'Test',
      transactionDate: transactionDate,
      createdAt: now,
      updatedAt: now,
    );
  }

  ExpensesController _buildController() {
    final expenseRepository = InMemoryExpenseRepository();
    final validation = ExpenseValidationService();
    final locationRepository = InMemoryLocationRepository();
    final expenseTypeRepository = InMemoryExpenseTypeRepository([]);
    final attachmentStorage = AttachmentFileStorage();
    final attachmentValidator = AttachmentValidationService();
    return ExpensesController(
      createExpenseUseCase: CreateExpenseUseCase(expenseRepository, validation),
      updateExpenseUseCase: UpdateExpenseUseCase(expenseRepository, validation),
      deleteExpenseUseCase: DeleteExpenseUseCase(expenseRepository),
      getExpensesByDateRangeUseCase: GetExpensesByDateRangeUseCase(
        expenseRepository,
      ),
      locationRepository: locationRepository,
      expenseTypeRepository: expenseTypeRepository,
      dataRefreshNotifier: DataRefreshNotifier(),
      createAttachmentUseCase: CreateAttachmentUseCase(
        InMemoryAttachmentRepository(),
        attachmentStorage,
        attachmentValidator,
      ),
      deleteAttachmentsForReferenceUseCase: DeleteAttachmentsForReferenceUseCase(
        InMemoryAttachmentRepository(),
        attachmentStorage,
      ),
    );
  }

  group('ExpensesController sorting', () {
    late ExpensesController controller;

    setUp(() {
      controller = _buildController();
      controller.state = controller.state.copyWith(
        expenses: [
          _buildExpense(
            id: 'newer',
            transactionDate: DateTime.utc(2025, 11, 24),
          ),
          _buildExpense(
            id: 'older',
            transactionDate: DateTime.utc(2025, 11, 20),
          ),
        ],
      );
    });

    test('sorts ascending when requested', () {
      controller.setSortDirection(SortDirection.ascending);

      expect(controller.state.expenses.first.id, 'older');
      expect(controller.state.sortDirection, SortDirection.ascending);
    });

    test('sorts descending when requested', () {
      controller
        ..setSortDirection(SortDirection.ascending)
        ..setSortDirection(SortDirection.descending);

      expect(controller.state.expenses.first.id, 'newer');
      expect(controller.state.sortDirection, SortDirection.descending);
    });
  });

  group('ExpensesController grouping', () {
    late ExpensesController controller;

    setUp(() {
      controller = _buildController();
    });

    test('toggles grouping state', () {
      expect(controller.state.groupByType, isFalse);
      controller.toggleGrouping(true);
      expect(controller.state.groupByType, isTrue);
      controller.toggleGrouping(false);
      expect(controller.state.groupByType, isFalse);
    });
  });
}
