import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/presentation/screens/expenses/widgets/expenses_history_view.dart';

void main() {
  final testExpenses = [
    Expense(
      id: '1',
      amount: 100,
      description: 'Test 1',
      transactionDate: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      locationId: 'loc1',
      expenseTypeId: 'type1',
    ),
    Expense(
      id: '2',
      amount: 200,
      description: 'Test 2',
      transactionDate: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      locationId: 'loc1',
      expenseTypeId: 'type2',
    ),
    Expense(
      id: '3',
      amount: 300,
      description: 'Test 3',
      transactionDate: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      locationId: 'loc1',
      expenseTypeId: 'type1',
    ),
  ];

  String? typeNameResolver(String id) {
    return id == 'type1' ? 'Type One' : 'Type Two';
  }

  testWidgets('renders expenses list without grouping by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpensesHistoryView(
            expenses: testExpenses,
            isLoading: false,
            isPaging: false,
            canLoadMore: false,
            onEdit: (_) {},
            onDelete: (_) {},
            typeNameResolver: typeNameResolver,
          ),
        ),
      ),
    );

    // In default mode:
    // 'Type One' appears in titles of 2 expense cards.
    // 'Type Two' appears in title of 1 expense card.
    // Since Card > ListTile > Title combines "$locationName · $typeName",
    // we look for the text containing the type name.
    // find.text('Type One') might fail if it's part of a larger string 'loc1 · Type One'.
    // Use find.textContaining instead.

    expect(find.textContaining('Type One'), findsNWidgets(2));
    expect(find.textContaining('Type Two'), findsOneWidget);

    // Ensure headers (exact match 'Type One') are NOT present (only the composed titles exist)
    // But wait, if the header is just 'Type One', find.text('Type One') would find it.
    // The composed title is 'loc1 · Type One'. find.text('Type One') won't match that.
    // So find.text('Type One') effectively checks for headers only.
    expect(find.text('Type One'), findsNothing);
  });

  testWidgets('renders grouped expenses with headers when enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpensesHistoryView(
            expenses: testExpenses,
            isLoading: false,
            isPaging: false,
            canLoadMore: false,
            groupByType: true,
            onEdit: (_) {},
            onDelete: (_) {},
            typeNameResolver: typeNameResolver,
          ),
        ),
      ),
    );

    // In grouped mode:
    // 'Type One' header (exact match) + 'Type One' in 2 cards (partial match)
    // 'Type Two' header (exact match) + 'Type Two' in 1 card (partial match)

    // Check for headers (exact text match)
    expect(find.text('Type One'), findsOneWidget);
    expect(find.text('Type Two'), findsOneWidget);

    // Check for total occurrences (header + cards) using textContaining
    expect(find.textContaining('Type One'), findsNWidgets(3));
    expect(find.textContaining('Type Two'), findsNWidgets(2));
  });
}
