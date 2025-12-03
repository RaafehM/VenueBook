import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/attachment_providers.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_management_screen.dart';

import '../../../support/in_memory_attachment_repository.dart';
import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_expense_type_repository.dart';
import '../../../support/in_memory_location_repository.dart';

void main() {
  group('ExpensesManagementScreen', () {
    testWidgets('shows empty state when no expenses exist', (tester) async {
      final expenseRepository = InMemoryExpenseRepository();
      final typeRepository = InMemoryExpenseTypeRepository();
      final locationRepository = InMemoryLocationRepository();
      final attachmentRepository = InMemoryAttachmentRepository();
      final attachmentStorage = AttachmentFileStorage();
      await _seedLocation(locationRepository, id: 'loc-1', name: 'Downtown');
      await typeRepository.seed(_expenseType(id: 'salary', name: 'Salary'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseRepositoryProvider.overrideWithValue(expenseRepository),
            expenseTypeRepositoryProvider.overrideWithValue(typeRepository),
            locationRepositoryProvider.overrideWithValue(locationRepository),
            attachmentRepositoryProvider.overrideWithValue(attachmentRepository),
            attachmentStorageProvider.overrideWithValue(attachmentStorage),
          ],
          child: const MaterialApp(home: ExpensesManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No expenses recorded'), findsOneWidget);
      expect(find.text('Add Expense'), findsOneWidget);
      expect(find.textContaining('Date range'), findsOneWidget);
      expect(find.text('All locations'), findsOneWidget);
      expect(find.text('All expense types'), findsOneWidget);
    });

    testWidgets('renders list of expenses', (tester) async {
      final expenseRepository = InMemoryExpenseRepository();
      final typeRepository = InMemoryExpenseTypeRepository();
      final locationRepository = InMemoryLocationRepository();
      final attachmentRepository = InMemoryAttachmentRepository();
      final attachmentStorage = AttachmentFileStorage();
      await _seedLocation(locationRepository, id: 'loc-1', name: 'Downtown');
      await typeRepository.seed(_expenseType(id: 'salary', name: 'Salary'));
      // Use a date within the last 7 days (default range)
      final expenseDate = DateTime.now().subtract(const Duration(days: 1));
      await expenseRepository.seed(
        Expense(
          id: 'expense-1',
          locationId: 'loc-1',
          expenseTypeId: 'salary',
          amount: 450,
          description: 'Weekly payroll',
          transactionDate: expenseDate,
          createdAt: expenseDate,
          updatedAt: expenseDate,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseRepositoryProvider.overrideWithValue(expenseRepository),
            expenseTypeRepositoryProvider.overrideWithValue(typeRepository),
            locationRepositoryProvider.overrideWithValue(locationRepository),
            attachmentRepositoryProvider.overrideWithValue(attachmentRepository),
            attachmentStorageProvider.overrideWithValue(attachmentStorage),
          ],
          child: const MaterialApp(home: ExpensesManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('Downtown'), findsOneWidget);
      expect(find.textContaining('Salary'), findsOneWidget);
      expect(find.textContaining('450'), findsOneWidget);
      expect(find.textContaining('Date range'), findsOneWidget);
    });
  });
}

Future<void> _seedLocation(
  InMemoryLocationRepository repository, {
  required String id,
  required String name,
}) async {
  final now = DateTime.utc(2025, 11, 24);
  await repository.seed(
    Location(
      id: id,
      name: name,
      description: '',
      createdAt: now,
      updatedAt: now,
      isActive: true,
      ownershipShares: [
        OwnershipShare(
          id: '${id}_share',
          locationId: id,
          ownerName: 'Owner',
          sharePercentage: 100,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-1',
        ),
      ],
    ),
  );
}

ExpenseType _expenseType({required String id, required String name}) {
  final now = DateTime.utc(2025, 11, 24);
  return ExpenseType(id: id, name: name, createdAt: now, updatedAt: now);
}
