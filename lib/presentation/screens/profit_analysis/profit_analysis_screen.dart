import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/presentation/screens/profit_analysis/profit_analysis_controller.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

class ProfitAnalysisScreen extends ConsumerWidget {
  const ProfitAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profitAnalysisControllerProvider);
    final controller = ref.read(profitAnalysisControllerProvider.notifier);

    final isMobile = PlatformUtils.isMobilePlatform();
    final drawerScope = ShellDrawerScope.maybeOf(context);
    final showDrawerButton = isMobile && drawerScope != null;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: showDrawerButton
              ? IconButton(
                  icon: const Icon(Icons.menu),
                  tooltip: 'Open navigation',
                  onPressed: drawerScope.openDrawer,
                )
              : null,
          title: const Text('Profit Analysis'),
          actions: [
            if (isMobile)
              IconButton(
                icon: const Icon(Icons.filter_list),
                tooltip: 'Filters',
                onPressed: () => _showFilterBottomSheet(
                  context,
                  state.quickRange,
                  state.range,
                  controller,
                ),
              ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: state.isLoading ? null : controller.refresh,
            ),
          ],
          bottom: TabBar(
            tabs: const [
              Tab(text: 'Overview', icon: Icon(Icons.dashboard_outlined)),
              Tab(text: 'Details', icon: Icon(Icons.list_outlined)),
            ],
          ),
        ),
        body: Column(
          children: [
            if (state.errorMessage != null)
              _ErrorBanner(
                message: state.errorMessage!,
                onDismiss: controller.dismissError,
              ),
            if (state.isLoading) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.refresh,
                child: TabBarView(
                  children: [
                    // Tab 1: Overview
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (!isMobile)
                          _RangeControls(
                            quickRange: state.quickRange,
                            range: state.range,
                            onQuickRangeSelected: (range) =>
                                controller.applyQuickRange(range),
                            onRangePicked: (picked) =>
                                controller.setCustomRange(picked),
                          ),
                        if (!isMobile) const SizedBox(height: 16),
                        _SummaryGrid(summary: state.summary),
                        if (state.undistributedProfit.abs() > 0.01) ...[
                          const SizedBox(height: 16),
                          _UndistributedNotice(amount: state.undistributedProfit),
                        ],
                        const SizedBox(height: 24),
                        if (state.ownerShares.isNotEmpty) ...[
                          _ShareholderBreakdownCard(rows: state.ownerShares),
                          const SizedBox(height: 24),
                        ],
                      ],
                    ),
                    // Tab 2: Details
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 800;
                        if (isWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 2,
                                child: ListView(
                                  padding: const EdgeInsets.all(16),
                                  children: [
                                    _LocationBreakdownCard(rows: state.locations),
                                    if (!state.hasData)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 16),
                                        child: Text(
                                          'No profit data recorded for this period. Enter sales, expenses, '
                                          'and withdrawals to see breakdowns.',
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                color: Theme.of(context).dividerColor,
                              ),
                              SizedBox(
                                width: 320,
                                child: ListView(
                                  padding: const EdgeInsets.all(16),
                                  children: [
                                    _ProfitSummaryCard(summary: state.summary),
                                    const SizedBox(height: 16),
                                    _OwnerTotalsCard(
                                      rows: state.ownerShares,
                                      locations: state.locations,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        } else {
                          return ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              _ProfitSummaryCard(summary: state.summary),
                              const SizedBox(height: 16),
                              _LocationBreakdownCard(rows: state.locations),
                              const SizedBox(height: 16),
                              _OwnerTotalsCard(
                                rows: state.ownerShares,
                                locations: state.locations,
                              ),
                              if (!state.hasData)
                                const Padding(
                                  padding: EdgeInsets.only(top: 16),
                                  child: Text(
                                    'No profit data recorded for this period. Enter sales, expenses, '
                                    'and withdrawals to see breakdowns.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                            ],
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFilterBottomSheet(
    BuildContext context,
    ProfitAnalysisQuickRange quickRange,
    DateTimeRange range,
    ProfitAnalysisController controller,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          minChildSize: 0.4,
          maxChildSize: 0.8,
          expand: false,
          builder: (context, scrollController) {
            return SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Text(
                          'Date Range',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      child: _RangeControls(
                        quickRange: quickRange,
                        range: range,
                        onQuickRangeSelected: (range) async {
                          await controller.applyQuickRange(range);
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                        onRangePicked: (picked) async {
                          await controller.setCustomRange(picked);
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _RangeControls extends StatelessWidget {
  const _RangeControls({
    required this.quickRange,
    required this.range,
    required this.onQuickRangeSelected,
    required this.onRangePicked,
  });

  final ProfitAnalysisQuickRange quickRange;
  final DateTimeRange range;
  final Future<void> Function(ProfitAnalysisQuickRange range)
  onQuickRangeSelected;
  final Future<void> Function(DateTimeRange range) onRangePicked;

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobilePlatform();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isMobile)
          DropdownButtonFormField<ProfitAnalysisQuickRange>(
            initialValue: quickRange,
            decoration: const InputDecoration(
              labelText: 'Time Period',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            ),
            isExpanded: true,
            items: ProfitAnalysisQuickRange.values.map((value) {
              return DropdownMenuItem<ProfitAnalysisQuickRange>(
                value: value,
                child: Text(_labelFor(value)),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                if (value == ProfitAnalysisQuickRange.custom) {
                  _pickCustomRange(context);
                } else {
                  onQuickRangeSelected(value);
                }
              }
            },
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ProfitAnalysisQuickRange.values.map((value) {
              return ChoiceChip(
                label: Text(_labelFor(value)),
                selected: quickRange == value,
                onSelected: value == ProfitAnalysisQuickRange.custom
                    ? (_) => unawaited(_pickCustomRange(context))
                    : (_) => unawaited(onQuickRangeSelected(value)),
              );
            }).toList(),
          ),
        const SizedBox(height: 8),
        DateRangeFilterChip(
          label: 'Range',
          range: range,
          onRangeChanged: onRangePicked,
          firstDate: DateTime(DateTime.now().year - 5, 1, 1),
          lastDate: DateTime.now(),
        ),
        const SizedBox(height: 4),
        Text(_formatRange(range), style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  String _labelFor(ProfitAnalysisQuickRange range) {
    switch (range) {
      case ProfitAnalysisQuickRange.today:
        return 'Today';
      case ProfitAnalysisQuickRange.week:
        return 'Week';
      case ProfitAnalysisQuickRange.month:
        return 'Month';
      case ProfitAnalysisQuickRange.quarter:
        return 'Quarter';
      case ProfitAnalysisQuickRange.year:
        return 'Year';
      case ProfitAnalysisQuickRange.custom:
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

  Future<void> _pickCustomRange(BuildContext context) async {
    final today = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 5, 1, 1),
      lastDate: today,
      initialDateRange: range,
    );
    if (picked != null) {
      await onRangePicked(picked);
    }
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final ProfitAnalysisSummary summary;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryCard(
        title: 'Gross Profit',
        value: _formatCurrency(summary.grossProfit),
        subtitle: 'Sales minus expenses',
        icon: Icons.payments_outlined,
        color: Colors.blue.shade700,
      ),
      _SummaryCard(
        title: 'Total Sales',
        value: _formatCurrency(summary.totalSales),
        subtitle: 'Recorded sales for range',
        icon: Icons.trending_up,
        color: Colors.green.shade700,
      ),
      _SummaryCard(
        title: 'Total Expenses',
        value: _formatCurrency(summary.totalExpenses),
        subtitle: 'Recorded expenses for range',
        icon: Icons.trending_down,
        color: Colors.red.shade600,
      ),
      _SummaryCard(
        title: 'Withdrawals',
        value: _formatCurrency(summary.totalWithdrawals),
        subtitle: 'Owner withdrawals ledger',
        icon: Icons.account_balance_wallet_outlined,
        color: Colors.orange.shade700,
      ),
      _SummaryCard(
        title: 'Net Profit',
        value: _formatCurrency(summary.netProfit),
        subtitle: 'Gross profit minus withdrawals',
        icon: Icons.check_circle_outline,
        color: Colors.teal.shade700,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;

        int crossAxisCount;
        double childAspectRatio;
        if (maxWidth >= 1200) {
          crossAxisCount = 3;
          childAspectRatio = 1.2;
        } else if (maxWidth >= 800) {
          crossAxisCount = 2;
          childAspectRatio = 1.15;
        } else if (maxWidth >= 560) {
          crossAxisCount = 2;
          childAspectRatio = 1.3;
        } else {
          crossAxisCount = 1;
          childAspectRatio = 1.9;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: childAspectRatio,
          ),
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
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

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withOpacity(0.15),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _LocationBreakdownCard extends StatelessWidget {
  const _LocationBreakdownCard({required this.rows});

  final List<ProfitAnalysisLocationRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Location Breakdown',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              const Text('No location data for this period.')
            else
              Column(
                children: rows
                    .map(
                      (row) => _LocationExpansionTile(row: row),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _LocationExpansionTile extends StatelessWidget {
  const _LocationExpansionTile({required this.row});

  final ProfitAnalysisLocationRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: theme.dividerColor.withOpacity(0.5),
        ),
      ),
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          row.locationName,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          'Sales ${_formatCurrency(row.totalSales)} · '
          'Expenses ${_formatCurrency(row.totalExpenses)} · '
          'Net ${_formatCurrency(row.netProfit)}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Text(
          _formatCurrency(row.distributableProfit),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Owner Allocations',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                ...row.ownerAllocations
                    .map(
                      (allocation) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                allocation.ownerName,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              '${allocation.percentage.toStringAsFixed(1)}%',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(width: 16),
                            Text(
                              _formatCurrency(allocation.amount),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    ,
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
}

class _ShareholderBreakdownCard extends StatelessWidget {
  const _ShareholderBreakdownCard({required this.rows});

  final List<OwnerNetShareRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.people_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Shareholder Breakdown',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              const Text('No owner distributions for this period.')
            else
              ...rows.map(
                (row) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              row.ownerName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _formatCurrency(row.amount),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                ),
                                if (row.withdrawals > 0) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Withdrawals: ${_formatCurrency(row.withdrawals)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Colors.orange.shade700,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'After withdrawals: ${_formatCurrency(row.profitAfterWithdrawalsValue)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w500,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .tertiary,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${row.percentageOfNet.toStringAsFixed(1)}%',
                              style: Theme.of(context).textTheme.bodyMedium,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                      if (row.withdrawals == 0 && rows.any((r) => r.withdrawals > 0))
                        const SizedBox(height: 4),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
}

class _ProfitSummaryCard extends StatelessWidget {
  const _ProfitSummaryCard({required this.summary});

  final ProfitAnalysisSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profit Summary',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            _SummaryRow(
              label: 'Gross Profit',
              value: _formatCurrency(summary.grossProfit),
              color: Colors.blue.shade700,
            ),
            const SizedBox(height: 12),
            _SummaryRow(
              label: 'Total Withdrawals',
              value: _formatCurrency(summary.totalWithdrawals),
              color: Colors.orange.shade700,
            ),
            const Divider(height: 24),
            _SummaryRow(
              label: 'Net Profit',
              value: _formatCurrency(summary.netProfit),
              color: Colors.teal.shade700,
              isBold: true,
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _OwnerTotalsCard extends StatelessWidget {
  const _OwnerTotalsCard({
    required this.rows,
    required this.locations,
  });

  final List<OwnerNetShareRow> rows;
  final List<ProfitAnalysisLocationRow> locations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Owner Totals',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              const Text('No owner distributions for this period.')
            else
              Column(
                children: rows
                    .map(
                      (row) => _OwnerExpansionTile(
                        row: row,
                        locations: locations,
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

class _OwnerExpansionTile extends StatelessWidget {
  const _OwnerExpansionTile({
    required this.row,
    required this.locations,
  });

  final OwnerNetShareRow row;
  final List<ProfitAnalysisLocationRow> locations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Find all locations where this owner has allocations
    final ownerLocationBreakdowns = <_OwnerLocationBreakdown>[];
    for (final location in locations) {
      final allocation = location.ownerAllocations.firstWhere(
        (alloc) => alloc.ownerName == row.ownerName,
        orElse: () => const OwnerAllocationRow(
          ownerName: '',
          percentage: 0,
          amount: 0,
        ),
      );
      if (allocation.ownerName.isNotEmpty && allocation.amount > 0) {
        ownerLocationBreakdowns.add(
          _OwnerLocationBreakdown(
            locationName: location.locationName,
            profit: allocation.amount,
          ),
        );
      }
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: theme.dividerColor.withOpacity(0.5),
        ),
      ),
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          row.ownerName,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          'Total Profit: ${_formatCurrency(row.amount)}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Text(
          _formatCurrency(row.profitAfterWithdrawalsValue),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Location breakdown
                if (ownerLocationBreakdowns.isNotEmpty) ...[
                  Text(
                    'Profit by Location',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ...ownerLocationBreakdowns
                      .map(
                        (breakdown) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  breakdown.locationName,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Text(
                                _formatCurrency(breakdown.profit),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      ,
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                ],
                // Profit before withdrawals
                _OwnerTotalRow(
                  label: 'Profit Before Withdrawals',
                  value: _formatCurrency(row.amount),
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 8),
                // Withdrawals
                _OwnerTotalRow(
                  label: 'Withdrawals',
                  value: _formatCurrency(row.withdrawals),
                  color: Colors.orange.shade700,
                ),
                const SizedBox(height: 8),
                // Profit after withdrawals
                _OwnerTotalRow(
                  label: 'Profit After Withdrawals',
                  value: _formatCurrency(row.profitAfterWithdrawalsValue),
                  color: theme.colorScheme.tertiary,
                  isBold: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
}

class _OwnerLocationBreakdown {
  const _OwnerLocationBreakdown({
    required this.locationName,
    required this.profit,
  });

  final String locationName;
  final double profit;
}

class _OwnerTotalRow extends StatelessWidget {
  const _OwnerTotalRow({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _UndistributedNotice extends StatelessWidget {
  const _UndistributedNotice({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MaterialBanner(
      padding: const EdgeInsets.all(12),
      elevation: 0,
      backgroundColor: theme.colorScheme.tertiaryContainer,
      content: Text(
        'There is ${_formatCurrency(amount.abs())} that could not be '
        '${amount >= 0 ? 'distributed' : 'allocated'} due to rounding or zero-profit periods.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onTertiaryContainer,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {},
          child: const Text('DISMISS'),
        ),
      ],
    );
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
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
