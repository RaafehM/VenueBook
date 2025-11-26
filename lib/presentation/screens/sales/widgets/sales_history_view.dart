import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/sale.dart';

typedef SaleCallback = void Function(Sale sale);

class SalesHistoryView extends StatefulWidget {
  const SalesHistoryView({
    super.key,
    required this.sales,
    required this.isLoading,
    required this.isPaging,
    required this.canLoadMore,
    required this.onEdit,
    required this.onDelete,
    this.onLoadMore,
    this.locationNameResolver,
    this.onManageAttachments,
  });

  final List<Sale> sales;
  final bool isLoading;
  final bool isPaging;
  final bool canLoadMore;
  final Future<void> Function()? onLoadMore;
  final SaleCallback onEdit;
  final SaleCallback onDelete;
  final String? Function(String id)? locationNameResolver;
  final SaleCallback? onManageAttachments;

  @override
  State<SalesHistoryView> createState() => _SalesHistoryViewState();
}

class _SalesHistoryViewState extends State<SalesHistoryView> {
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
    final threshold = 200.0;
    if (_scrollController.position.extentAfter < threshold) {
      widget.onLoadMore!();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading && widget.sales.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.sales.isEmpty) {
      return const _EmptySalesState();
    }

    final itemCount = widget.sales.length + (widget.isPaging ? 1 : 0);

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index >= widget.sales.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final sale = widget.sales[index];
        final locationName =
            widget.locationNameResolver?.call(sale.locationId) ??
            sale.locationId;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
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
                  if (widget.onManageAttachments != null) ...[
                    IconButton(
                      icon: const Icon(Icons.attach_file_outlined),
                      tooltip: 'Manage attachments',
                      onPressed: () => widget.onManageAttachments!(sale),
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
                    onPressed: () => widget.onEdit(sale),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Delete sale',
                    onPressed: () => widget.onDelete(sale),
                  ),
                ],
              ),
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
