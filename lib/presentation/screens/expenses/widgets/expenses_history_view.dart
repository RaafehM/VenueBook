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
    this.locationNameResolver,
    this.typeNameResolver,
  });

  final List<Expense> expenses;
  final bool isLoading;
  final ExpenseCallback onEdit;
  final ExpenseCallback onDelete;
  final String? Function(String id)? locationNameResolver;
  final String? Function(String id)? typeNameResolver;

  @override
  Widget build(BuildContext context) {
    if (isLoading && expenses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (expenses.isEmpty) {
      return const _EmptyExpensesState();
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: expenses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final expense = expenses[index];
        final locationName =
            locationNameResolver?.call(expense.locationId) ??
            expense.locationId;
        final typeName =
            typeNameResolver?.call(expense.expenseTypeId) ??
            expense.expenseTypeId;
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
                  _formatDate(expense.transactionDate),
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
                Text(
                  _formatCurrency(expense.amount),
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
      },
    );
  }

  String _formatDate(DateTime date) =>
      date.toLocal().toString().split(' ').first;

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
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
