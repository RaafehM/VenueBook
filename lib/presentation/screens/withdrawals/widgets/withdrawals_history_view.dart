import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';

typedef OwnerWithdrawalCallback = void Function(OwnerWithdrawal withdrawal);

class WithdrawalsHistoryView extends StatelessWidget {
  const WithdrawalsHistoryView({
    super.key,
    required this.withdrawals,
    required this.isLoading,
    required this.onEdit,
    required this.onDelete,
    this.ownerNameResolver,
  });

  final List<OwnerWithdrawal> withdrawals;
  final bool isLoading;
  final OwnerWithdrawalCallback onEdit;
  final OwnerWithdrawalCallback onDelete;
  final String? Function(String id)? ownerNameResolver;

  @override
  Widget build(BuildContext context) {
    if (isLoading && withdrawals.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (withdrawals.isEmpty) {
      return const _EmptyWithdrawalsState();
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: withdrawals.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final withdrawal = withdrawals[index];
        final ownerName =
            ownerNameResolver?.call(withdrawal.accountOwnerId) ??
            withdrawal.accountOwnerId;
        return _WithdrawalCard(
          withdrawal: withdrawal,
          ownerName: ownerName,
          onEdit: () => onEdit(withdrawal),
          onDelete: () => onDelete(withdrawal),
        );
      },
    );
  }
}

class _WithdrawalCard extends StatefulWidget {
  const _WithdrawalCard({
    required this.withdrawal,
    required this.ownerName,
    required this.onEdit,
    required this.onDelete,
  });

  final OwnerWithdrawal withdrawal;
  final String ownerName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_WithdrawalCard> createState() => _WithdrawalCardState();
}

class _WithdrawalCardState extends State<_WithdrawalCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => setState(() => _isExpanded = !_isExpanded),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.ownerName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDate(widget.withdrawal.withdrawalDate),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatCurrency(widget.withdrawal.amount),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                  ),
                ],
              ),
            ),
            if (_isExpanded) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Purpose',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.withdrawal.purpose,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                          onPressed: widget.onEdit,
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Delete'),
                          onPressed: widget.onDelete,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      tooltip: 'Edit withdrawal',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
                      onPressed: widget.onEdit,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      tooltip: 'Delete withdrawal',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
                      onPressed: widget.onDelete,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      date.toLocal().toString().split(' ').first;

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
}

class _EmptyWithdrawalsState extends StatelessWidget {
  const _EmptyWithdrawalsState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No withdrawals recorded',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Record your first withdrawal to see it listed here.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ],
    );
  }
}

