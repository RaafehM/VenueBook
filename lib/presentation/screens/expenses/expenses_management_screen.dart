import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_controller.dart';
import 'package:venuebook/presentation/screens/expenses/widgets/expenses_form_dialog.dart';
import 'package:venuebook/presentation/screens/expenses/widgets/expenses_history_view.dart';

class ExpensesManagementScreen extends ConsumerWidget {
  const ExpensesManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expensesControllerProvider);
    final controller = ref.read(expensesControllerProvider.notifier);

    final canCreate =
        state.locationNames.isNotEmpty && state.expenseTypeNames.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses Entry & History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: state.isLoading ? null : controller.refresh,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isSaving || !canCreate
            ? null
            : () => _showCreateDialog(context, controller, state),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismiss: controller.dismissError,
            ),
          Expanded(
            child: ExpensesHistoryView(
              expenses: state.expenses,
              isLoading: state.isLoading,
              locationNameResolver: state.locationNameFor,
              typeNameResolver: state.expenseTypeNameFor,
              onEdit: (expense) =>
                  _showEditDialog(context, controller, state, expense),
              onDelete: (expense) =>
                  _confirmDelete(context, controller, expense),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(
    BuildContext context,
    ExpensesController controller,
    ExpensesState state,
  ) async {
    final result = await showExpenseFormDialog(
      context: context,
      locationNames: state.locationNames,
      expenseTypeNames: state.expenseTypeNames,
    );
    if (result != null) {
      await controller.createExpense(result);
    }
  }

  Future<void> _showEditDialog(
    BuildContext context,
    ExpensesController controller,
    ExpensesState state,
    Expense expense,
  ) async {
    final result = await showExpenseFormDialog(
      context: context,
      initialExpense: expense,
      locationNames: state.locationNames,
      expenseTypeNames: state.expenseTypeNames,
    );
    if (result != null) {
      await controller.updateExpense(expense.id, result);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ExpensesController controller,
    Expense expense,
  ) async {
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete expense'),
            content: Text(
              'Delete the expense recorded on '
              '${expense.transactionDate.toLocal().toString().split(' ').first}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (confirm) {
      await controller.deleteExpense(expense.id);
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      content: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      actions: [TextButton(onPressed: onDismiss, child: const Text('DISMISS'))],
    );
  }
}
