import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_controller.dart';
import 'package:venuebook/presentation/screens/expenses/widgets/expenses_form_dialog.dart';
import 'package:venuebook/presentation/screens/expenses/widgets/expenses_history_view.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/sort_direction.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_manager_sheet.dart';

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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _ExpensesFilters(state: state, controller: controller),
          ),
          Expanded(
            child: ExpensesHistoryView(
              expenses: state.expenses,
              groupByType: state.groupByType,
              isLoading: state.isLoading,
              isPaging: state.isPaging,
              canLoadMore: state.hasMore,
              locationNameResolver: state.locationNameFor,
              typeNameResolver: state.expenseTypeNameFor,
              onEdit: (expense) =>
                  _showEditDialog(context, controller, state, expense),
              onDelete: (expense) =>
                  _confirmDelete(context, controller, expense),
              onManageAttachments: (expense) =>
                  _showAttachments(context, expense),
              onLoadMore: controller.loadMore,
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

  Future<void> _showAttachments(BuildContext context, Expense expense) {
    final dateText = expense.transactionDate
        .toLocal()
        .toString()
        .split(' ')
        .first;
    return AttachmentManagerSheet.show(
      context,
      referenceType: AttachmentReferenceType.expense,
      referenceId: expense.id,
      title: 'Expense attachments · $dateText',
    );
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

class _ExpensesFilters extends StatelessWidget {
  const _ExpensesFilters({required this.state, required this.controller});

  final ExpensesState state;
  final ExpensesController controller;

  @override
  Widget build(BuildContext context) {
    final range = resolveLocalRange(state.filterStart, state.filterEnd);

    final locationItems = state.locationNames.entries
        .map(
          (entry) => DropdownMenuItem<String?>(
            value: entry.key,
            child: Text(entry.value),
          ),
        )
        .toList(growable: false);

    final expenseTypeItems = state.expenseTypeNames.entries
        .map(
          (entry) => DropdownMenuItem<String?>(
            value: entry.key,
            child: Text(entry.value),
          ),
        )
        .toList(growable: false);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DateRangeFilterChip(
              range: range,
              onRangeChanged: (picked) async {
                controller.setFilters(
                  start: rangeStartUtc(picked.start),
                  end: rangeEndUtc(picked.end),
                );
                await controller.refresh();
              },
            ),
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String?>(
                initialValue: state.locationId,
                decoration: const InputDecoration(labelText: 'Location'),
                isExpanded: true,
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All locations'),
                  ),
                  ...locationItems,
                ],
                onChanged: (value) async {
                  controller.setFilters(locationId: value);
                  await controller.refresh();
                },
              ),
            ),
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String?>(
                initialValue: state.expenseTypeId,
                decoration: const InputDecoration(labelText: 'Expense type'),
                isExpanded: true,
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All expense types'),
                  ),
                  ...expenseTypeItems,
                ],
                onChanged: (value) async {
                  controller.setFilters(expenseTypeId: value);
                  await controller.refresh();
                },
              ),
            ),
            SegmentedButton<SortDirection>(
              segments: const [
                ButtonSegment(
                  value: SortDirection.descending,
                  label: Text('Newest first'),
                  icon: Icon(Icons.south),
                ),
                ButtonSegment(
                  value: SortDirection.ascending,
                  label: Text('Oldest first'),
                  icon: Icon(Icons.north),
                ),
              ],
              selected: {state.sortDirection},
              onSelectionChanged: (selection) {
                controller.setSortDirection(selection.first);
              },
            ),
            FilterChip(
              label: const Text('Group by Type'),
              selected: state.groupByType,
              onSelected: (selected) {
                controller.toggleGrouping(selected);
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Reset filters'),
              onPressed: () async {
                final now = DateTime.now();
                controller.setFilters(
                  start: rangeStartUtc(now.subtract(const Duration(days: 7))),
                  end: rangeEndUtc(now),
                  locationId: null,
                  expenseTypeId: null,
                );
                await controller.refresh();
              },
            ),
          ],
        ),
      ),
    );
  }
}
