import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/presentation/screens/sales/sales_controller.dart';
import 'package:venuebook/presentation/screens/sales/widgets/sales_form_dialog.dart';
import 'package:venuebook/presentation/screens/sales/widgets/sales_history_view.dart';

class SalesManagementScreen extends ConsumerWidget {
  const SalesManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(salesControllerProvider);
    final controller = ref.read(salesControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Entry & History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: state.isLoading ? null : controller.refresh,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isSaving || state.locationNames.isEmpty
            ? null
            : () => _showCreateDialog(context, controller, state),
        icon: const Icon(Icons.add),
        label: const Text('Add Sale'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismiss: controller.dismissError,
            ),
          Expanded(
            child: SalesHistoryView(
              sales: state.sales,
              isLoading: state.isLoading,
              locationNameResolver: state.locationNameFor,
              onEdit: (sale) =>
                  _showEditDialog(context, controller, state, sale),
              onDelete: (sale) =>
                  _confirmDelete(context, controller, state, sale),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(
    BuildContext context,
    SalesController controller,
    SalesState state,
  ) async {
    final result = await showSaleFormDialog(
      context: context,
      locationNames: state.locationNames,
    );
    if (result != null) {
      await controller.createSale(result);
    }
  }

  Future<void> _showEditDialog(
    BuildContext context,
    SalesController controller,
    SalesState state,
    Sale sale,
  ) async {
    final result = await showSaleFormDialog(
      context: context,
      initialSale: sale,
      locationNames: state.locationNames,
    );
    if (result != null) {
      await controller.updateSale(sale.id, result);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SalesController controller,
    SalesState state,
    Sale sale,
  ) async {
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete sale'),
            content: Text(
              'Are you sure you want to delete the sale on '
              '${sale.transactionDate.toLocal().toString().split(' ').first}?',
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
      await controller.deleteSale(sale.id);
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
