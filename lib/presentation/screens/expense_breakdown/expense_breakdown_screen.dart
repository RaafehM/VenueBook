import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/expense/expense_breakdown_report_use_case.dart';
import 'package:venuebook/presentation/screens/expense_breakdown/expense_breakdown_controller.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

enum BreakdownViewType {
  byLocation,
  byType,
}

class ExpenseBreakdownScreen extends ConsumerWidget {
  const ExpenseBreakdownScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expenseBreakdownControllerProvider);
    final controller = ref.read(expenseBreakdownControllerProvider.notifier);
    final range = resolveLocalRange(state.filterStart, state.filterEnd);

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
          title: const Text('Expense Breakdown'),
          actions: [
            if (isMobile)
              IconButton(
                icon: const Icon(Icons.filter_list),
                tooltip: 'Filters',
                onPressed: () => _showFilterBottomSheet(context, state, controller, range),
              ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: state.isLoading ? null : controller.refresh,
            ),
          ],
          bottom: TabBar(
            tabs: const [
              Tab(text: 'By Location', icon: Icon(Icons.store_outlined)),
              Tab(text: 'By Type', icon: Icon(Icons.category_outlined)),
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
            if (!isMobile)
              Padding(
                padding: const EdgeInsets.all(16),
                child: _BreakdownFilters(
                  state: state,
                  controller: controller,
                  range: range,
                ),
              ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  _BreakdownBody(
                    state: state,
                    onRefresh: controller.refresh,
                    viewType: BreakdownViewType.byLocation,
                  ),
                  _BreakdownBody(
                    state: state,
                    onRefresh: controller.refresh,
                    viewType: BreakdownViewType.byType,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFilterBottomSheet(
    BuildContext context,
    ExpenseBreakdownState state,
    ExpenseBreakdownController controller,
    DateTimeRange range,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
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
                          'Filters',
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
                      child: _BreakdownFilters(
                        state: state,
                        controller: controller,
                        range: range,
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

class _BreakdownFilters extends StatelessWidget {
  const _BreakdownFilters({
    required this.state,
    required this.controller,
    required this.range,
  });

  final ExpenseBreakdownState state;
  final ExpenseBreakdownController controller;
  final DateTimeRange range;

  @override
  Widget build(BuildContext context) {
    final locationEntries = state.locationNames.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final expenseTypeEntries = state.expenseTypeNames.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    final isMobile = PlatformUtils.isMobilePlatform();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DateRangeFilterChip(
                    range: range,
                    onRangeChanged: (picked) => controller.applyDateRange(picked),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: state.locationId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Location'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All locations'),
                      ),
                      ...locationEntries.map(
                        (entry) => DropdownMenuItem<String?>(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: (value) => controller.setLocationFilter(value),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: state.expenseTypeId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Expense type'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All expense types'),
                      ),
                      ...expenseTypeEntries.map(
                        (entry) => DropdownMenuItem<String?>(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: (value) => controller.setExpenseTypeFilter(value),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Reset filters'),
                    onPressed: controller.resetFilters,
                  ),
                ],
              )
            : Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DateRangeFilterChip(
                    range: range,
                    onRangeChanged: (picked) => controller.applyDateRange(picked),
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String?>(
                      initialValue: state.locationId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Location'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All locations'),
                        ),
                        ...locationEntries.map(
                          (entry) => DropdownMenuItem<String?>(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        ),
                      ],
                      onChanged: (value) => controller.setLocationFilter(value),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String?>(
                      initialValue: state.expenseTypeId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Expense type'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All expense types'),
                        ),
                        ...expenseTypeEntries.map(
                          (entry) => DropdownMenuItem<String?>(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        ),
                      ],
                      onChanged: (value) => controller.setExpenseTypeFilter(value),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Reset filters'),
                    onPressed: controller.resetFilters,
                  ),
                ],
              ),
      ),
    );
  }
}

class _BreakdownBody extends StatelessWidget {
  const _BreakdownBody({
    required this.state,
    required this.onRefresh,
    this.viewType = BreakdownViewType.byLocation,
  });

  final ExpenseBreakdownState state;
  final Future<void> Function() onRefresh;
  final BreakdownViewType viewType;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.groups.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(total: state.totalAmount),
          const SizedBox(height: 16),
          if (state.groups.isEmpty)
            const _EmptyState()
          else
            ...state.groups.map(
              (group) => _BreakdownCard(
                group: group,
                totalAmount: state.totalAmount,
                viewType: viewType,
              ),
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.group,
    required this.totalAmount,
    this.viewType = BreakdownViewType.byLocation,
  });

  final ExpenseBreakdownGroup group;
  final double totalAmount;
  final BreakdownViewType viewType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percentText = '${group.percentageOfTotal.toStringAsFixed(1)}%';
    final comparisonText = totalAmount == 0
        ? '0% of total expenses'
        : '$percentText of total expenses';
    final progressValue = (group.percentageOfTotal.clamp(0, 100)) / 100.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        key: ValueKey(group.expenseTypeId),
        title: Text(group.expenseTypeName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_formatCurrency(group.amount)} · $comparisonText',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progressValue),
          ],
        ),
        children: [
          if (group.locationShares.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No location data available for this type.'),
            )
          else
            ...group.locationShares.map(
              (share) => ListTile(
                title: Text(share.locationName),
                subtitle: Text(
                  '${share.percentageOfGroup.toStringAsFixed(1)}% of type',
                ),
                trailing: Text(_formatCurrency(share.amount)),
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total Expenses',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _formatCurrency(total),
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: const [
            Icon(Icons.insights_outlined, size: 36),
            SizedBox(height: 12),
            Text(
              'No expense data found for this range.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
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

String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
