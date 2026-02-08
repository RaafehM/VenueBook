import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/expense_type/expense_type_use_cases.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/presentation/screens/expense_types/expense_type_controller.dart';
import 'package:venuebook/presentation/screens/expense_types/widgets/expense_type_form_dialog.dart';
import 'package:venuebook/presentation/screens/expense_types/widgets/expense_type_list_view.dart';

class ExpenseTypeManagementScreen extends ConsumerWidget {
  const ExpenseTypeManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expenseTypesControllerProvider);
    final controller = ref.read(expenseTypesControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Types'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : () => controller.refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-expense-types',
        onPressed: state.isSaving
            ? null
            : () => _handleCreateType(context, controller),
        icon: const Icon(Icons.add),
        label: const Text('Add Type'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismissed: controller.dismissError,
            ),
          Expanded(
            child: ExpenseTypeListView(
              types: state.types,
              isLoading: state.isLoading,
              selectedTypeId: state.selectedTypeId,
              onSelect: controller.selectType,
              onCreateRequest: () => _handleCreateType(context, controller),
              onEdit: (type) => _handleEditType(context, controller, type),
              onArchive: (type) => _handleArchiveType(context, controller, type),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreateType(
    BuildContext context,
    ExpenseTypesController controller,
  ) async {
    final result = await showExpenseTypeFormDialog(context: context);
    if (result == null || !context.mounted) {
      return;
    }

    final command = CreateExpenseTypeCommand(name: result.name);
    final useCaseResult = await controller.createType(command);
    _showSnackBar(context, useCaseResult, successMessage: 'Type created');
  }

  Future<void> _handleEditType(
    BuildContext context,
    ExpenseTypesController controller,
    ExpenseType expenseType,
  ) async {
    final result = await showExpenseTypeFormDialog(
      context: context,
      initialType: expenseType,
    );
    if (result == null || !context.mounted) {
      return;
    }

    final command = UpdateExpenseTypeCommand(
      id: expenseType.id,
      name: result.name,
      isActive: result.isActive,
    );
    final useCaseResult = await controller.updateType(command);
    _showSnackBar(context, useCaseResult, successMessage: 'Type updated');
  }

  Future<void> _handleArchiveType(
    BuildContext context,
    ExpenseTypesController controller,
    ExpenseType expenseType,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Expense Type'),
        content: Text(
          'Archive "${expenseType.name}"? Existing expenses will remain '
          'but the type will be hidden from selection.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final useCaseResult = await controller.archiveType(expenseType.id);
    _showSnackBar(context, useCaseResult, successMessage: 'Type archived');
  }

  void _showSnackBar(
    BuildContext context,
    UseCaseResult<dynamic> result, {
    required String successMessage,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(
        SnackBar(content: Text('$successMessage successfully')),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Operation failed'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onDismissed,
  });

  final String message;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.red.shade50,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: Colors.red.shade900),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              color: Colors.red.shade700,
              onPressed: onDismissed,
            ),
          ],
        ),
      ),
    );
  }
}

