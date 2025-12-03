import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/presentation/screens/expense_breakdown/expense_breakdown_screen.dart';

import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_expense_type_repository.dart';
import '../../../support/in_memory_location_repository.dart';

void main() {
  group('ExpenseBreakdownScreen', () {
    testWidgets('shows empty state when no expenses exist', (tester) async {
      final expenseRepository = InMemoryExpenseRepository();
      final locationRepository = InMemoryLocationRepository();
      final typeRepository = InMemoryExpenseTypeRepository();
      await _seedLocation(locationRepository, id: 'loc-1', name: 'Downtown');
      await typeRepository.seed(_expenseType(id: 'salary', name: 'Salary'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseRepositoryProvider.overrideWithValue(expenseRepository),
            locationRepositoryProvider.overrideWithValue(locationRepository),
            expenseTypeRepositoryProvider.overrideWithValue(typeRepository),
          ],
          child: const MaterialApp(home: ExpenseBreakdownScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Expense Breakdown'), findsOneWidget);
      expect(
        find.text('No expense data found for this range.'),
        findsOneWidget,
      );
      expect(find.text('Total Expenses'), findsOneWidget);
      expect(find.text('Reset filters'), findsOneWidget);
    });

    testWidgets('renders grouped breakdown data', (tester) async {
      final expenseRepository = InMemoryExpenseRepository();
      final locationRepository = InMemoryLocationRepository();
      final typeRepository = InMemoryExpenseTypeRepository();
      await _seedLocation(locationRepository, id: 'loc-1', name: 'Downtown');
      await _seedLocation(locationRepository, id: 'loc-2', name: 'Airport');
      await typeRepository.seed(_expenseType(id: 'salary', name: 'Salary'));

      final timestamp = DateTime.now().toUtc();
      await expenseRepository.seed(
        Expense(
          id: 'expense-1',
          locationId: 'loc-1',
          expenseTypeId: 'salary',
          amount: 600,
          description: 'Weekly payroll',
          transactionDate: timestamp,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
      await expenseRepository.seed(
        Expense(
          id: 'expense-2',
          locationId: 'loc-2',
          expenseTypeId: 'salary',
          amount: 400,
          description: 'Staff pay',
          transactionDate: timestamp,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseRepositoryProvider.overrideWithValue(expenseRepository),
            locationRepositoryProvider.overrideWithValue(locationRepository),
            expenseTypeRepositoryProvider.overrideWithValue(typeRepository),
          ],
          child: const MaterialApp(home: ExpenseBreakdownScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('1000.00 AED'), findsOneWidget);

      await tester.tap(find.text('Salary'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Downtown'), findsOneWidget);
      expect(find.textContaining('Airport'), findsOneWidget);
      expect(find.textContaining('% of type'), findsNWidgets(2));
    });
  });
}

Future<void> _seedLocation(
  InMemoryLocationRepository repository, {
  required String id,
  required String name,
}) async {
  final now = DateTime.utc(2025, 1, 1);
  await repository.seed(
    Location(
      id: id,
      name: name,
      description: '',
      createdAt: now,
      updatedAt: now,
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
  final now = DateTime.utc(2025, 1, 1);
  return ExpenseType(id: id, name: name, createdAt: now, updatedAt: now);
}
