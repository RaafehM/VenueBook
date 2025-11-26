import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/expense.dart';

typedef ExpenseCallback = void Function(Expense expense);

class ExpensesHistoryView extends StatefulWidget {
  const ExpensesHistoryView({
    super.key,
    required this.expenses,
    required this.isLoading,
    required this.isPaging,
    required this.canLoadMore,
    required this.onEdit,
    required this.onDelete,
    this.groupByType = false,
    this.locationNameResolver,
    this.typeNameResolver,
    this.onManageAttachments,
    this.onLoadMore,
  });

  final List<Expense> expenses;
  final bool isLoading;
  final bool isPaging;
  final bool canLoadMore;
  final ExpenseCallback onEdit;
  final ExpenseCallback onDelete;
  final bool groupByType;
  final String? Function(String id)? locationNameResolver;
  final String? Function(String id)? typeNameResolver;
  final ExpenseCallback? onManageAttachments;
  final Future<void> Function()? onLoadMore;

  @override
  State<ExpensesHistoryView> createState() => _ExpensesHistoryViewState();
}

class _ExpensesHistoryViewState extends State<ExpensesHistoryView> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (widget.onLoadMore == null ||
        !widget.canLoadMore ||
        widget.isPaging ||
        !_scrollController.hasClients) {
      return;
    }
    const threshold = 200.0;
    if (_scrollController.position.extentAfter < threshold) {
      widget.onLoadMore!();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading && widget.expenses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.expenses.isEmpty) {
      return const _EmptyExpensesState();
    }

    if (widget.groupByType) {
      final widgets = _buildGroupedWidgets(context);
      final itemCount = widgets.length + (widget.isPaging ? 1 : 0);
      return ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index >= widgets.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return widgets[index];
        },
      );
    }

    final itemCount = widget.expenses.length + (widget.isPaging ? 1 : 0);
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= widget.expenses.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return _ExpenseCard(
          expense: widget.expenses[index],
          onEdit: widget.onEdit,
          onDelete: widget.onDelete,
          locationNameResolver: widget.locationNameResolver,
          typeNameResolver: widget.typeNameResolver,
          onManageAttachments: widget.onManageAttachments,
        );
      },
    );
  }

  List<Widget> _buildGroupedWidgets(BuildContext context) {
    final groups = <String, List<Expense>>{};
    for (final expense in widget.expenses) {
      final typeName =
          widget.typeNameResolver?.call(expense.expenseTypeId) ??
          expense.expenseTypeId;
      groups.putIfAbsent(typeName, () => []).add(expense);
    }
    final sortedKeys = groups.keys.toList()..sort();
    final widgets = <Widget>[];
    for (final typeName in sortedKeys) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Text(
            typeName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      );
      widgets.addAll(
        groups[typeName]!.map(
          (expense) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ExpenseCard(
              expense: expense,
              onEdit: widget.onEdit,
              onDelete: widget.onDelete,
              locationNameResolver: widget.locationNameResolver,
              typeNameResolver: widget.typeNameResolver,
              onManageAttachments: widget.onManageAttachments,
            ),
          ),
        ),
      );
      widgets.add(const SizedBox(height: 16));
    }
    return widgets;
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
