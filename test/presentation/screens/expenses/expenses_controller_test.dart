import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_controller.dart';
import 'package:venuebook/presentation/shared/sort_direction.dart';

import '../../../support/in_memory_attachment_repository.dart';
import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_expense_type_repository.dart';
import '../../../support/in_memory_location_repository.dart';

void main() {
  Expense buildExpense({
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

  ExpensesController buildController({
    InMemoryExpenseRepository? expenseRepository,
    InMemoryLocationRepository? locationRepository,
    InMemoryExpenseTypeRepository? expenseTypeRepository,
  }) {
    final repo = expenseRepository ?? InMemoryExpenseRepository();
    final validation = ExpenseValidationService();
    final locRepo = locationRepository ?? InMemoryLocationRepository();
    final typeRepo = expenseTypeRepository ?? InMemoryExpenseTypeRepository([]);
    final attachmentStorage = AttachmentFileStorage();
    final attachmentValidator = AttachmentValidationService();
    return ExpensesController(
      createExpenseUseCase: CreateExpenseUseCase(repo, validation),
      updateExpenseUseCase: UpdateExpenseUseCase(repo, validation),
      deleteExpenseUseCase: DeleteExpenseUseCase(repo),
      getExpensesByDateRangeUseCase: GetExpensesByDateRangeUseCase(repo),
      locationRepository: locRepo,
      expenseTypeRepository: typeRepo,
      dataRefreshNotifier: DataRefreshNotifier(),
      createAttachmentUseCase: CreateAttachmentUseCase(
        InMemoryAttachmentRepository(),
        attachmentStorage,
        attachmentValidator,
      ),
      deleteAttachmentsForReferenceUseCase:
          DeleteAttachmentsForReferenceUseCase(
            InMemoryAttachmentRepository(),
            attachmentStorage,
          ),
    );
  }

  group('ExpensesController sorting', () {
    late ExpensesController controller;

    setUp(() {
      controller = buildController();
      controller.state = controller.state.copyWith(
        expenses: [
          buildExpense(
            id: 'newer',
            transactionDate: DateTime.utc(2025, 11, 24),
          ),
          buildExpense(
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

  Location buildLocation() {
    final now = DateTime.now().toUtc();
    return Location(
      id: 'loc-1',
      name: 'Main Hall',
      description: null,
      createdAt: now,
      updatedAt: now,
      isActive: true,
      ownershipShares: [
        OwnershipShare(
          id: 'share-1',
          locationId: 'loc-1',
          ownerName: 'Owner 1',
          sharePercentage: 100,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-1',
        ),
      ],
    );
  }

  ExpenseType buildExpenseType() {
    final now = DateTime.now().toUtc();
    return ExpenseType(
      id: 'type-1',
      name: 'Supplies',
      createdAt: now,
      updatedAt: now,
    );
  }

  group('ExpensesController grouping', () {
    late ExpensesController controller;

    setUp(() {
      controller = buildController();
    });

    test('toggles grouping state', () {
      expect(controller.state.groupByType, isFalse);
      controller.toggleGrouping(true);
      expect(controller.state.groupByType, isTrue);
      controller.toggleGrouping(false);
      expect(controller.state.groupByType, isFalse);
    });
  });

  group('ExpensesController pagination', () {
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryLocationRepository locationRepository;
    late InMemoryExpenseTypeRepository expenseTypeRepository;
    late ExpensesController controller;

    setUp(() async {
      expenseRepository = InMemoryExpenseRepository();
      locationRepository = InMemoryLocationRepository();
      expenseTypeRepository = InMemoryExpenseTypeRepository();
      await locationRepository.seed(buildLocation());
      await expenseTypeRepository.seed(buildExpenseType());
      controller = buildController(
        expenseRepository: expenseRepository,
        locationRepository: locationRepository,
        expenseTypeRepository: expenseTypeRepository,
      );
      final now = DateTime.now().toUtc();
      for (var i = 0; i < 60; i++) {
        await expenseRepository.seed(
          buildExpense(
            id: 'expense-$i',
            transactionDate: now.subtract(Duration(minutes: i)),
          ),
        );
      }
      await controller.refresh();
    });

    test('loadMore appends additional expenses when available', () async {
      expect(controller.state.expenses.length, 50);
      expect(controller.state.hasMore, isTrue);

      await controller.loadMore();

      expect(controller.state.expenses.length, 60);
      expect(controller.state.hasMore, isFalse);
    });
  });
}
