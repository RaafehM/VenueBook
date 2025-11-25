import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/expense_type.dart';

typedef ExpenseTypeCallback = void Function(ExpenseType expenseType);

class ExpenseTypeListView extends StatelessWidget {
  const ExpenseTypeListView({
    super.key,
    required this.types,
    required this.isLoading,
    required this.selectedTypeId,
    required this.onSelect,
    required this.onCreateRequest,
    required this.onEdit,
    required this.onArchive,
  });

  final List<ExpenseType> types;
  final bool isLoading;
  final String? selectedTypeId;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreateRequest;
  final ExpenseTypeCallback onEdit;
  final ExpenseTypeCallback onArchive;

  @override
  Widget build(BuildContext context) {
    if (isLoading && types.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (types.isEmpty) {
      return _EmptyTypesState(onCreateRequest: onCreateRequest);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                'Expense Types',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: onCreateRequest,
                icon: const Icon(Icons.add),
                label: const Text('Add Type'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: types.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final type = types[index];
              final isSelected = type.id == selectedTypeId;
              return Card(
                color: isSelected
                    ? Theme.of(context).colorScheme.secondaryContainer
                    : null,
                child: ListTile(
                  onTap: () => onSelect(type.id),
                  title: Text(type.name),
                  subtitle: Text(
                    type.isActive ? 'Active' : 'Archived',
                    style: TextStyle(
                      color:
                          type.isActive ? Colors.green.shade700 : Colors.grey,
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit expense type',
                        onPressed: () => onEdit(type),
                      ),
                      IconButton(
                        icon: const Icon(Icons.archive_outlined),
                        tooltip: 'Archive expense type',
                        onPressed: type.isActive ? () => onArchive(type) : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EmptyTypesState extends StatelessWidget {
  const _EmptyTypesState({required this.onCreateRequest});

  final VoidCallback onCreateRequest;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.category_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No expense types yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your first expense type to categorize expenses.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreateRequest,
              icon: const Icon(Icons.add),
              label: const Text('Add Type'),
            ),
          ],
        ),
      ),
    );
  }
}

