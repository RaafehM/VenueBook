import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/sale.dart';

typedef SaleCallback = void Function(Sale sale);

class SalesHistoryView extends StatelessWidget {
  const SalesHistoryView({
    super.key,
    required this.sales,
    required this.isLoading,
    required this.onEdit,
    required this.onDelete,
    this.locationNameResolver,
    this.onManageAttachments,
  });

  final List<Sale> sales;
  final bool isLoading;
  final SaleCallback onEdit;
  final SaleCallback onDelete;
  final String? Function(String id)? locationNameResolver;
  final SaleCallback? onManageAttachments;

  @override
  Widget build(BuildContext context) {
    if (isLoading && sales.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (sales.isEmpty) {
      return const _EmptySalesState();
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sales.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final sale = sales[index];
        final locationName =
            locationNameResolver?.call(sale.locationId) ?? sale.locationId;
        return Card(
          child: ListTile(
            title: Text(
              locationName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(sale.transactionDate),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (sale.notes != null && sale.notes!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      sale.notes!,
                      maxLines: 2,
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
                    onPressed: () => onManageAttachments!(sale),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  _formatCurrency(sale.amount),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(width: 12),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit sale',
                  onPressed: () => onEdit(sale),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete sale',
                  onPressed: () => onDelete(sale),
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

class _EmptySalesState extends StatelessWidget {
  const _EmptySalesState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No sales recorded',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Use the Add Sale button to log your first entry.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
