import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/reports/location_report_use_case.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_controller.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

class LocationReportScreen extends ConsumerWidget {
  const LocationReportScreen({super.key, this.initialLocationId});

  final String? initialLocationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      locationReportControllerProvider(initialLocationId),
    );
    final controller = ref.watch(
      locationReportControllerProvider(initialLocationId).notifier,
    );

    final isMobile = PlatformUtils.isMobilePlatform();
    final drawerScope = ShellDrawerScope.maybeOf(context);
    final showDrawerButton = isMobile && drawerScope != null;

    return Scaffold(
      appBar: AppBar(
        leading: showDrawerButton
            ? IconButton(
                icon: const Icon(Icons.menu),
                tooltip: 'Open navigation',
                onPressed: drawerScope.openDrawer,
              )
            : null,
        title: const Text('Location Reports'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: state.isLoading ? null : controller.refresh,
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismissed: controller.dismissError,
            ),
          if (state.isLoading) const LinearProgressIndicator(minHeight: 2),
          Padding(
            padding: const EdgeInsets.all(16),
            child: PlatformUtils.isMobilePlatform()
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LocationDropdown(
                        locations: state.locations,
                        selectedLocationId: state.selectedLocationId,
                        onChanged: state.isLoading ? null : controller.setLocation,
                      ),
                      const SizedBox(height: 12),
                      DateRangeFilterChip(
                        label: 'Period',
                        range: state.localRange,
                        onRangeChanged: controller.applyDateRange,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: controller.resetFilters,
                        icon: const Icon(Icons.filter_alt_off_outlined),
                        label: const Text('Reset filters'),
                      ),
                    ],
                  )
                : Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _LocationDropdown(
                        locations: state.locations,
                        selectedLocationId: state.selectedLocationId,
                        onChanged: state.isLoading ? null : controller.setLocation,
                      ),
                      DateRangeFilterChip(
                        label: 'Period',
                        range: state.localRange,
                        onRangeChanged: controller.applyDateRange,
                      ),
                      TextButton.icon(
                        onPressed: controller.resetFilters,
                        icon: const Icon(Icons.filter_alt_off_outlined),
                        label: const Text('Reset filters'),
                      ),
                    ],
                  ),
          ),
          const Divider(height: 1),
          Expanded(child: _ReportBody(state: state)),
        ],
      ),
    );
  }
}

class _ReportBody extends ConsumerWidget {
  const _ReportBody({required this.state});

  final LocationReportState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!state.hasLocations) {
      return const _EmptyState(
        icon: Icons.store_outlined,
        message: 'Add a location to view location-specific reports.',
      );
    }

    if (state.report == null) {
      if (state.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return const _EmptyState(
        icon: Icons.insights_outlined,
        message: 'Select a location to generate the report.',
      );
    }

    final report = state.report!;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report.location.name,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (report.location.description != null &&
              report.location.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                report.location.description!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: 24),
          _SummaryRow(report: report),
          const SizedBox(height: 16),
          _OwnerShareCard(ownerShares: report.ownerShares),
          const SizedBox(height: 16),
          _DailySnapshotCard(
            snapshots: report.dailySnapshots,
            start: report.start,
            end: report.end,
          ),
          const SizedBox(height: 16),
          _TransactionsCard.sales(sales: report.sales),
          const SizedBox(height: 16),
          _TransactionsCard.expenses(expenses: report.expenses),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _LocationDropdown extends StatelessWidget {
  const _LocationDropdown({
    required this.locations,
    required this.selectedLocationId,
    required this.onChanged,
  });

  final List<Location> locations;
  final String? selectedLocationId;
  final ValueChanged<String?>? onChanged;

  static const String _allLocationsValue = '__ALL_LOCATIONS__';

  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) {
      return const SizedBox.shrink();
    }
    final effectiveValue = selectedLocationId ?? _allLocationsValue;
    return DropdownButton<String>(
      value: effectiveValue,
      onChanged: onChanged == null
          ? null
          : (value) => onChanged!(
                value == _allLocationsValue ? null : value,
              ),
      hint: const Text('Select location'),
      isExpanded: true,
      items: [
        const DropdownMenuItem(
          value: _allLocationsValue,
          child: Text('All Locations'),
        ),
        ...locations
            .map(
              (location) => DropdownMenuItem(
                value: location.id,
                child: Text(
                  location.isActive
                      ? location.name
                      : '${location.name} (Archived)',
                ),
              ),
            )
            ,
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.report});

  final LocationReport report;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _SummaryCard(
        label: 'Total Sales',
        amount: report.totalSales,
        icon: Icons.trending_up,
        color: Colors.teal,
      ),
      _SummaryCard(
        label: 'Total Expenses',
        amount: report.totalExpenses,
        icon: Icons.trending_down,
        color: Colors.orange,
      ),
      _SummaryCard(
        label: 'Net Profit',
        amount: report.netProfit,
        icon: Icons.payments_outlined,
        color: report.netProfit >= 0 ? Colors.green : Colors.red,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        if (isWide) {
          return Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
              const SizedBox(width: 12),
              Expanded(child: cards[2]),
            ],
          );
        }
        return Column(
          children: cards
              .map(
                (card) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: card,
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String label;
  final double amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 4),
                  Text(
                    _formatCurrency(amount),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerShareCard extends StatelessWidget {
  const _OwnerShareCard({required this.ownerShares});

  final List<LocationOwnerShare> ownerShares;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ownership Distribution',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (ownerShares.isEmpty)
              const Text('No ownership shares found for this location.')
            else
              ...ownerShares.map(
                (share) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(share.ownerName),
                  subtitle: Text(
                    '${share.percentage.toStringAsFixed(1)}% of net profit',
                  ),
                  trailing: Text(_formatCurrency(share.amount)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DailySnapshotCard extends StatelessWidget {
  const _DailySnapshotCard({
    required this.snapshots,
    required this.start,
    required this.end,
  });

  final List<DailyLocationReportSnapshot> snapshots;
  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) {
    // Filter snapshots strictly to the report date range
    // Both report dates and snapshot dates are in UTC
    // Compare by date components to ensure strict month boundaries
    final rangeStart = start.toUtc();
    final rangeEnd = end.toUtc();
    
    final filteredSnapshots = snapshots.where((snapshot) {
      final snapshotDate = snapshot.date.toUtc();
      // Compare date components (year, month, day) to ensure strict boundaries
      // Snapshot date must be on or after rangeStart and on or before rangeEnd
      final snapshotDay = DateTime.utc(
        snapshotDate.year,
        snapshotDate.month,
        snapshotDate.day,
      );
      final startDay = DateTime.utc(
        rangeStart.year,
        rangeStart.month,
        rangeStart.day,
      );
      final endDay = DateTime.utc(
        rangeEnd.year,
        rangeEnd.month,
        rangeEnd.day,
      );
      // Use inclusive boundaries: snapshot date must be >= start and <= end
      return !snapshotDay.isBefore(startDay) && !snapshotDay.isAfter(endDay);
    }).toList();

    // Calculate totals only from filtered snapshots
    double totalSales = 0;
    double totalExpenses = 0;
    for (final snapshot in filteredSnapshots) {
      totalSales += snapshot.totalSales;
      totalExpenses += snapshot.totalExpenses;
    }
    final totalProfit = totalSales - totalExpenses;

    if (filteredSnapshots.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Daily Performance'),
              SizedBox(height: 8),
              Text('No transactions were recorded for this period.'),
            ],
          ),
        ),
      );
    }

    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(16),
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Sales')),
            DataColumn(label: Text('Expenses')),
            DataColumn(label: Text('Profit')),
          ],
          rows: [
            ...filteredSnapshots
                .map(
                  (snapshot) => DataRow(
                    cells: [
                      DataCell(
                        Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(snapshot.date.toLocal()),
                        ),
                      ),
                      DataCell(Text(_formatCurrency(snapshot.totalSales))),
                      DataCell(Text(_formatCurrency(snapshot.totalExpenses))),
                      DataCell(Text(_formatCurrency(snapshot.profit))),
                    ],
                  ),
                )
                ,
            // Totals row
            DataRow(
              cells: [
                const DataCell(
                  Text(
                    'Total',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataCell(
                  Text(
                    _formatCurrency(totalSales),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataCell(
                  Text(
                    _formatCurrency(totalExpenses),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataCell(
                  Text(
                    _formatCurrency(totalProfit),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionsCard extends StatelessWidget {
  const _TransactionsCard._({
    required this.title,
    required this.icon,
    required this.entries,
    required this.subtitleBuilder,
  });

  factory _TransactionsCard.sales({required List<Sale> sales}) {
    return _TransactionsCard._(
      title: 'Sales',
      icon: Icons.receipt_long_outlined,
      entries: sales
          .map(
            (sale) => _TransactionEntry(
              id: sale.id,
              date: sale.transactionDate,
              amount: sale.amount,
              description: sale.notes,
            ),
          )
          .toList(growable: false),
      subtitleBuilder: (entry) => entry.description?.isNotEmpty == true
          ? entry.description!
          : 'No notes',
    );
  }

  factory _TransactionsCard.expenses({required List<Expense> expenses}) {
    return _TransactionsCard._(
      title: 'Expenses',
      icon: Icons.money_off_outlined,
      entries: expenses
          .map(
            (expense) => _TransactionEntry(
              id: expense.id,
              date: expense.transactionDate,
              amount: expense.amount,
              description: expense.description,
            ),
          )
          .toList(growable: false),
      subtitleBuilder: (entry) => entry.description ?? '',
    );
  }

  final String title;
  final IconData icon;
  final List<_TransactionEntry> entries;
  final String Function(_TransactionEntry entry) subtitleBuilder;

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
                Icon(icon),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Text(
                  '${entries.length} record${entries.length == 1 ? '' : 's'}',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              Text('No $title recorded for this period.')
            else
              ListView.separated(
                itemCount: entries.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatMediumDate(entry.date.toLocal()),
                    ),
                    subtitle: Text(subtitleBuilder(entry)),
                    trailing: Text(_formatCurrency(entry.amount)),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _TransactionEntry {
  const _TransactionEntry({
    required this.id,
    required this.date,
    required this.amount,
    this.description,
  });

  final String id;
  final DateTime date;
  final double amount;
  final String? description;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        margin: const EdgeInsets.all(48),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismissed});

  final String message;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      content: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      actions: [
        TextButton(onPressed: onDismissed, child: const Text('DISMISS')),
      ],
    );
  }
}

String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
