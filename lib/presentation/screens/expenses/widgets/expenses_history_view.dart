import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/expense.dart';

typedef ExpenseCallback = void Function(Expense expense);

class ExpensesHistoryView extends StatelessWidget {
  const ExpensesHistoryView({
    super.key,
    required this.expenses,
    required this.isLoading,
    required this.onEdit,
    required this.onDelete,
    this.groupByType = false,
    this.locationNameResolver,
    this.typeNameResolver,
    this.onManageAttachments,
  });

  final List<Expense> expenses;
  final bool isLoading;
  final ExpenseCallback onEdit;
  final ExpenseCallback onDelete;
  final bool groupByType;
  final String? Function(String id)? locationNameResolver;
  final String? Function(String id)? typeNameResolver;
  final ExpenseCallback? onManageAttachments;

  @override
  Widget build(BuildContext context) {
    if (isLoading && expenses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (expenses.isEmpty) {
      return const _EmptyExpensesState();
    }

    if (groupByType) {
      return _GroupedExpensesList(
        expenses: expenses,
        onEdit: onEdit,
        onDelete: onDelete,
        locationNameResolver: locationNameResolver,
        typeNameResolver: typeNameResolver,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: expenses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _ExpenseCard(
          expense: expenses[index],
          onEdit: onEdit,
          onDelete: onDelete,
          locationNameResolver: locationNameResolver,
          typeNameResolver: typeNameResolver,
          onManageAttachments: onManageAttachments,
        );
      },
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({
    required this.expense,
    required this.onEdit,
    required this.onDelete,
    this.locationNameResolver,
    this.typeNameResolver,
    this.onManageAttachments,
  });

  final Expense expense;
  final ExpenseCallback onEdit;
  final ExpenseCallback onDelete;
  final String? Function(String id)? locationNameResolver;
  final String? Function(String id)? typeNameResolver;
  final ExpenseCallback? onManageAttachments;

  @override
  Widget build(BuildContext context) {
    final locationName =
        locationNameResolver?.call(expense.locationId) ?? expense.locationId;
    final typeName =
        typeNameResolver?.call(expense.expenseTypeId) ?? expense.expenseTypeId;

    return Card(
      child: ListTile(
        title: Text(
          '$locationName · $typeName',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              expense.transactionDate.toLocal().toString().split(' ').first,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                expense.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onManageAttachments != null) ...[
              IconButton(
                icon: const Icon(Icons.attach_file_outlined),
                tooltip: 'Manage attachments',
                onPressed: () => onManageAttachments!(expense),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              '${expense.amount.toStringAsFixed(2)} AED',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(width: 12),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit expense',
              onPressed: () => onEdit(expense),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete expense',
              onPressed: () => onDelete(expense),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupedExpensesList extends StatelessWidget {
  const _GroupedExpensesList({
    required this.expenses,
    required this.onEdit,
    required this.onDelete,
    this.locationNameResolver,
    this.typeNameResolver,
  });

  final List<Expense> expenses;
  final ExpenseCallback onEdit;
  final ExpenseCallback onDelete;
  final String? Function(String id)? locationNameResolver;
  final String? Function(String id)? typeNameResolver;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Expense>>{};
    for (final expense in expenses) {
      final typeName =
          typeNameResolver?.call(expense.expenseTypeId) ??
          expense.expenseTypeId;
      groups.putIfAbsent(typeName, () => []).add(expense);
    }

    final sortedKeys = groups.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedKeys.length,
      itemBuilder: (context, index) {
        final typeName = sortedKeys[index];
        final groupExpenses = groups[typeName]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text(
                typeName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            ...groupExpenses.map(
              (expense) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ExpenseCard(
                  expense: expense,
                  onEdit: onEdit,
                  onDelete: onDelete,
                  locationNameResolver: locationNameResolver,
                  typeNameResolver: typeNameResolver,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class _EmptyExpensesState extends StatelessWidget {
  const _EmptyExpensesState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.money_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No expenses recorded',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Use the Add Expense button to log your first entry.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
