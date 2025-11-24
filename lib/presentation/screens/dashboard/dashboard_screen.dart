import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_controller.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_management_screen.dart';
import 'package:venuebook/presentation/screens/sales/sales_management_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardControllerProvider);
    final controller = ref.read(dashboardControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh dashboard',
            onPressed: state.isLoading ? null : controller.refresh,
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismiss: controller.dismissError,
            ),
          if (state.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _QuickRangeSelector(
                    selectedRange: state.quickRange,
                    onSelected: (range) => controller.applyQuickRange(range),
                    onPickCustomRange: () => _pickCustomRange(
                      context,
                      controller,
                      state.range,
                    ),
                    currentRange: state.range,
                  ),
                  const SizedBox(height: 16),
                  _QuickActions(
                    onAddSale: () => _openQuickEntry(
                      context,
                      const SalesManagementScreen(),
                    ),
                    onAddExpense: () => _openQuickEntry(
                      context,
                      const ExpensesManagementScreen(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SummaryGrid(summary: state.summary),
                  const SizedBox(height: 24),
                  _ExpenseBreakdownCard(entries: state.expenseBreakdown),
                  const SizedBox(height: 24),
                  _RecentTransactionsCard(transactions: state.transactions),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCustomRange(
    BuildContext context,
    DashboardController controller,
    DateTimeRange initialRange,
  ) async {
    final today = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: initialRange,
      firstDate: DateTime(today.year - 5, 1, 1),
      lastDate: today,
    );
    if (picked != null) {
      await controller.setCustomRange(picked);
    }
  }

  void _openQuickEntry(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}

class _QuickRangeSelector extends StatelessWidget {
  const _QuickRangeSelector({
    required this.selectedRange,
    required this.onSelected,
    required this.onPickCustomRange,
    required this.currentRange,
  });

  final DashboardQuickRange selectedRange;
  final ValueChanged<DashboardQuickRange> onSelected;
  final Future<void> Function() onPickCustomRange;
  final DateTimeRange currentRange;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: DashboardQuickRange.values
              .map(
                (range) => ChoiceChip(
                  label: Text(_labelForRange(range)),
                  selected: selectedRange == range,
                  onSelected: range == DashboardQuickRange.custom
                      ? (_) => onPickCustomRange()
                      : (_) => onSelected(range),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        Text(
          _formatRange(currentRange),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  String _labelForRange(DashboardQuickRange range) {
    switch (range) {
      case DashboardQuickRange.today:
        return 'Today';
      case DashboardQuickRange.week:
        return 'Week';
      case DashboardQuickRange.month:
        return 'Month';
      case DashboardQuickRange.quarter:
        return 'Quarter';
      case DashboardQuickRange.year:
        return 'Year';
      case DashboardQuickRange.custom:
        return 'Custom';
    }
  }

  String _formatRange(DateTimeRange range) {
    final start = _formatDate(range.start);
    final end = _formatDate(range.end);
    if (start == end) {
      return start;
    }
    return '$start – $end';
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final DashboardSummaryData summary;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryEntry(
        title: 'Total Sales',
        value: _formatCurrency(summary.totalSales),
        subtitle: 'Gross revenue for selected period',
        icon: Icons.trending_up,
        color: Colors.green.shade700,
      ),
      _SummaryEntry(
        title: 'Total Expenses',
        value: _formatCurrency(summary.totalExpenses),
        subtitle: 'All recorded expenses',
        icon: Icons.money_off,
        color: Colors.red.shade600,
      ),
      _SummaryEntry(
        title: 'Net Profit',
        value: _formatCurrency(summary.netProfit),
        subtitle: 'Sales minus expenses',
        icon: Icons.balance,
        color: Colors.blue.shade700,
      ),
      _SummaryEntry(
        title: 'Withdrawals',
        value: _formatCurrency(summary.totalWithdrawals),
        subtitle: 'Owner withdrawals ledger',
        icon: Icons.account_balance_wallet,
        color: Colors.orange.shade700,
      ),
      _SummaryEntry(
        title: 'Profit After Withdrawals',
        value: _formatCurrency(summary.profitAfterWithdrawals),
        subtitle: 'Distributable profit',
        icon: Icons.paid,
        color: Colors.teal.shade700,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        final isTablet = constraints.maxWidth > 600;
        final crossAxisCount = isWide
            ? 3
            : isTablet
                ? 2
                : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: isWide
                ? 1.8
                : isTablet
                    ? 1.7
                    : 2.4,
          ),
          itemBuilder: (context, index) => _SummaryCard(entry: cards[index]),
        );
      },
    );
  }

  String _formatCurrency(double amount) =>
      '${amount.toStringAsFixed(2)} AED';
}

class _SummaryEntry {
  _SummaryEntry({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.entry});

  final _SummaryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: entry.color.withOpacity(0.15),
                  child: Icon(entry.icon, color: entry.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              entry.value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              entry.subtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onAddSale,
    required this.onAddExpense,
  });

  final VoidCallback onAddSale;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        FilledButton.icon(
          icon: const Icon(Icons.trending_up),
          label: const Text('Add Sale'),
          onPressed: onAddSale,
        ),
        FilledButton.icon(
          icon: const Icon(Icons.money_off),
          label: const Text('Add Expense'),
          onPressed: onAddExpense,
        ),
      ],
    );
  }
}

class _ExpenseBreakdownCard extends StatelessWidget {
  const _ExpenseBreakdownCard({required this.entries});

  final List<ExpenseBreakdownEntry> entries;

  @override
  Widget build(BuildContext context) {
    final total = entries.fold<double>(0, (sum, entry) => sum + entry.amount);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Expense Breakdown',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              const Text('No expenses recorded for this period.')
            else
              Column(
                children: entries
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.expenseTypeName,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: total == 0
                                        ? 0
                                        : entry.amount / total,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text('${entry.amount.toStringAsFixed(2)} AED'),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecentTransactionsCard extends StatelessWidget {
  const _RecentTransactionsCard({required this.transactions});

  final List<DashboardTransactionViewData> transactions;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Transactions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (transactions.isEmpty)
              const Text('No recent activity recorded.')
            else
              Column(
                children: transactions
                    .map(
                      (transaction) => ListTile(
                        leading: Icon(
                          transaction.type == DashboardTransactionType.sale
                              ? Icons.trending_up
                              : Icons.money_off,
                          color:
                              transaction.type == DashboardTransactionType.sale
                                  ? Colors.green
                                  : Colors.red,
                        ),
                        title: Text(
                          '${transaction.locationName} · '
                          '${_labelForType(transaction.type)}',
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_formatDate(transaction.date)),
                            if (transaction.description != null &&
                                transaction.description!.isNotEmpty)
                              Text(
                                transaction.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                        trailing: Text(
                          '${transaction.amount.toStringAsFixed(2)} AED',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';

  String _labelForType(DashboardTransactionType type) {
    switch (type) {
      case DashboardTransactionType.sale:
        return 'Sale';
      case DashboardTransactionType.expense:
        return 'Expense';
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
      actions: [
        TextButton(
          onPressed: onDismiss,
          child: const Text('DISMISS'),
        ),
      ],
    );
  }
}

