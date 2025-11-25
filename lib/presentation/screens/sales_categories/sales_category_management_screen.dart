import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/presentation/screens/sales_categories/sales_category_controller.dart';
import 'package:venuebook/presentation/screens/sales_categories/widgets/sales_category_form_dialog.dart';
import 'package:venuebook/presentation/screens/sales_categories/widgets/sales_category_list_view.dart';

class SalesCategoryManagementScreen extends ConsumerWidget {
  const SalesCategoryManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(salesCategoriesControllerProvider);
    final controller = ref.read(salesCategoriesControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Categories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : () => controller.refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isSaving
            ? null
            : () => _handleCreateCategory(context, controller),
        icon: const Icon(Icons.add),
        label: const Text('Add Category'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismissed: controller.dismissError,
            ),
          Expanded(
            child: SalesCategoryListView(
              categories: state.categories,
              isLoading: state.isLoading,
              selectedCategoryId: state.selectedCategoryId,
              onSelect: controller.selectCategory,
              onCreateRequest: () => _handleCreateCategory(context, controller),
              onEdit: (category) =>
                  _handleEditCategory(context, controller, category),
              onArchive: (category) =>
                  _handleArchiveCategory(context, controller, category),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreateCategory(
    BuildContext context,
    SalesCategoriesController controller,
  ) async {
    final result = await showSalesCategoryFormDialog(context: context);
    if (result == null || !context.mounted) {
      return;
    }

    final command = CreateSalesCategoryCommand(
      name: result.name,
      description: result.description,
    );
    final useCaseResult = await controller.createCategory(command);
    if (!context.mounted) {
      return;
    }

    if (!useCaseResult.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(useCaseResult.error ?? 'Failed to create category'),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category created successfully')),
      );
    }
  }

  Future<void> _handleEditCategory(
    BuildContext context,
    SalesCategoriesController controller,
    SalesCategory category,
  ) async {
    final result = await showSalesCategoryFormDialog(
      context: context,
      initialCategory: category,
    );
    if (result == null || !context.mounted) {
      return;
    }

    final command = UpdateSalesCategoryCommand(
      id: category.id,
      name: result.name,
      description: result.description,
      isActive: result.isActive,
    );
    final useCaseResult = await controller.updateCategory(command);
    if (!context.mounted) {
      return;
    }

    if (!useCaseResult.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(useCaseResult.error ?? 'Failed to update category'),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category updated successfully')),
      );
    }
  }

  Future<void> _handleArchiveCategory(
    BuildContext context,
    SalesCategoriesController controller,
    SalesCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Category'),
        content: Text(
          'Are you sure you want to archive "${category.name}"? '
          'This will hide it from the active categories list.',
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

    final useCaseResult = await controller.archiveCategory(category.id);
    if (!context.mounted) {
      return;
    }

    if (!useCaseResult.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(useCaseResult.error ?? 'Failed to archive category'),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category archived successfully')),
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

