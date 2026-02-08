import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/expense.dart';

void main() {
  group('Expense', () {
    final now = DateTime.utc(2025, 11, 24);

    Expense buildExpense({
      String locationId = 'loc-1',
      String expenseTypeId = 'type-salary',
      double amount = 500,
      String description = 'Weekly salaries',
      DateTime? transactionDate,
    }) {
      return Expense(
        id: 'expense-1',
        locationId: locationId,
        expenseTypeId: expenseTypeId,
        amount: amount,
        description: description,
        transactionDate: transactionDate ?? now,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('trims identifiers and description', () {
      final expense = buildExpense(
        locationId: '  loc-1 ',
        expenseTypeId: '  type  ',
        description: '  Some notes  ',
      );

      expect(expense.locationId, 'loc-1');
      expect(expense.expenseTypeId, 'type');
      expect(expense.description, 'Some notes');
    });

    test('throws when description missing or too long', () {
      expect(() => buildExpense(description: '   '), throwsArgumentError);
      final longDescription = 'x' * (Expense.maxDescriptionLength + 1);
      expect(
        () => buildExpense(description: longDescription),
        throwsArgumentError,
      );
    });

    test('throws when amount invalid or date in future', () {
      expect(() => buildExpense(amount: -10), throwsArgumentError);
      expect(
        () => buildExpense(
          transactionDate: DateTime.now().toUtc().add(const Duration(days: 1)),
        ),
        throwsArgumentError,
      );
    });

    test('copyWith overrides requested fields', () {
      final expense = buildExpense();
      final updated = expense.copyWith(amount: 900, description: 'Updated');

      expect(updated.amount, 900);
      expect(updated.description, 'Updated');
      expect(updated.id, expense.id);
    });
  });
}
