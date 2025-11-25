import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/presentation/screens/expense_types/expense_type_management_screen.dart';

import '../../../support/in_memory_expense_type_repository.dart';

void main() {
  group('ExpenseTypeManagementScreen', () {
    final now = DateTime.utc(2025, 11, 24);

    ExpenseType buildType(String id, String name) {
      return ExpenseType(
        id: id,
        name: name,
        createdAt: now,
        updatedAt: now,
      );
    }

    testWidgets('shows empty state when no expense types exist', (tester) async {
      final repository = InMemoryExpenseTypeRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseTypeRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: ExpenseTypeManagementScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No expense types yet'), findsOneWidget);
      expect(find.text('Add Type'), findsWidgets);
    });

    testWidgets('renders expense types list', (tester) async {
      final repository = InMemoryExpenseTypeRepository();
      await repository.seed(buildType('type-1', 'Utilities'));
      await repository.seed(buildType('type-2', 'Maintenance'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseTypeRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: ExpenseTypeManagementScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Utilities'), findsWidgets);
      expect(find.text('Maintenance'), findsWidgets);
    });
  });
}

