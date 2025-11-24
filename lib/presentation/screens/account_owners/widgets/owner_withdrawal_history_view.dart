import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';

typedef OwnerWithdrawalCallback = void Function(OwnerWithdrawal withdrawal);

class OwnerWithdrawalHistoryView extends StatelessWidget {
  const OwnerWithdrawalHistoryView({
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
        return Card(
          child: ListTile(
            isThreeLine: true,
            title: Text(ownerName ?? withdrawal.accountOwnerId),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(withdrawal.withdrawalDate),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  withdrawal.purpose,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatCurrency(withdrawal.amount),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(width: 8),
                _ActionIconButton(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit withdrawal',
                  onPressed: () => onEdit(withdrawal),
                ),
                _ActionIconButton(
                  icon: Icons.delete_outline,
                  tooltip: 'Delete withdrawal',
                  onPressed: () => onDelete(withdrawal),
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

class _ActionIconButton extends StatelessWidget {
  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
      onPressed: onPressed,
    );
  }
}
