import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

typedef SalesCategoryCallback = void Function(SalesCategory category);

class SalesCategoryListView extends StatelessWidget {
  const SalesCategoryListView({
    super.key,
    required this.categories,
    required this.isLoading,
    required this.selectedCategoryId,
    required this.onSelect,
    required this.onCreateRequest,
    required this.onEdit,
    required this.onArchive,
  });

  final List<SalesCategory> categories;
  final bool isLoading;
  final String? selectedCategoryId;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreateRequest;
  final SalesCategoryCallback onEdit;
  final SalesCategoryCallback onArchive;

  @override
  Widget build(BuildContext context) {
    if (isLoading && categories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (categories.isEmpty) {
      return _EmptyCategoriesState(onCreateRequest: onCreateRequest);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                'Sales Categories',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: onCreateRequest,
                icon: const Icon(Icons.add),
                label: const Text('Add Category'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = category.id == selectedCategoryId;
              return Card(
                color: isSelected
                    ? Theme.of(context).colorScheme.secondaryContainer
                    : null,
                child: ListTile(
                  onTap: () => onSelect(category.id),
                  title: Text(category.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (category.description != null &&
                          category.description!.isNotEmpty)
                        Text(
                          category.description!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      const SizedBox(height: 4),
                      Text(
                        category.isActive ? 'Active' : 'Archived',
                        style: TextStyle(
                          color: category.isActive
                              ? Colors.green.shade700
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit category',
                        onPressed: () => onEdit(category),
                      ),
                      IconButton(
                        icon: const Icon(Icons.archive_outlined),
                        tooltip: 'Archive category',
                        onPressed: category.isActive
                            ? () => onArchive(category)
                            : null,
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

class _EmptyCategoriesState extends StatelessWidget {
  const _EmptyCategoriesState({required this.onCreateRequest});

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
              'No sales categories yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your first category to organize your sales.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreateRequest,
              icon: const Icon(Icons.add),
              label: const Text('Add Category'),
            ),
          ],
        ),
      ),
    );
  }
}

