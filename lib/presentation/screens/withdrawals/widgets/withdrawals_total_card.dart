import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';

class WithdrawalsTotalCard extends StatelessWidget {
  const WithdrawalsTotalCard({
    super.key,
    required this.withdrawals,
  });

  final List<OwnerWithdrawal> withdrawals;

  @override
  Widget build(BuildContext context) {
    final total = withdrawals.fold<double>(
      0,
      (sum, w) => sum + w.amount,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total Withdrawals',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${total.toStringAsFixed(2)} AED',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

