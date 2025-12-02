import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/entities/dashboard_metrics.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_controller.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_controller.dart';
import 'package:venuebook/presentation/screens/expenses/widgets/expenses_form_dialog.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_management_screen.dart';
import 'package:venuebook/presentation/screens/sales/sales_management_screen.dart';
import 'package:venuebook/presentation/screens/sales/sales_controller.dart';
import 'package:venuebook/presentation/screens/sales/widgets/sales_form_dialog.dart';
import 'package:venuebook/presentation/screens/dashboard/widgets/missed_day_history_dialog.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/widgets/charts/category_breakdown_pie_chart.dart';
import 'package:venuebook/presentation/widgets/charts/profit_by_location_bar_chart.dart';
import 'package:venuebook/presentation/widgets/charts/sales_expense_line_chart.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardControllerProvider);
    final controller = ref.read(dashboardControllerProvider.notifier);
    final saleLocationNames = ref.watch(
      salesControllerProvider.select((salesState) => salesState.locationNames),
    );
    final expenseLocationNames = ref.watch(
      expensesControllerProvider.select(
        (expensesState) => expensesState.locationNames,
      ),
    );
    final expenseTypeNames = ref.watch(
      expensesControllerProvider.select(
        (expensesState) => expensesState.expenseTypeNames,
      ),
    );

    final isMobile = PlatformUtils.isMobilePlatform();
    final drawerScope = ShellDrawerScope.maybeOf(context);
    final openShellDrawer = drawerScope?.openDrawer;
    final showDrawerButton = isMobile && openShellDrawer != null;
    final notifications = state.missedDayNotifications;
    final unreadNotificationCount =
        notifications.where((notification) => !notification.isDismissed).length;
    final hasUnreadNotifications = unreadNotificationCount > 0;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          leading: showDrawerButton
              ? IconButton(
                  icon: const Icon(Icons.menu),
                  tooltip: 'Open navigation',
                  onPressed: openShellDrawer,
                )
              : null,
          title: const Text('Dashboard'),
          actions: [
            _NotificationInboxButton(
              hasUnread: hasUnreadNotifications,
              onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh dashboard',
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
        endDrawerEnableOpenDragGesture: false,
        endDrawer: _NotificationDrawer(
          notifications: notifications,
          onDismissNotification: controller.dismissNotification,
          onDismissAll: controller.dismissAllNotifications,
          onViewHistory: () =>
              _openNotificationHistory(context, ref, controller),
          onOpenNotification: (notification) =>
              _handleNotificationTap(context, notification),
        ),
        floatingActionButton: isMobile
          ? FloatingActionButton(
              onPressed: () => _showQuickAddBottomSheet(
                context,
                ref,
                saleLocationNames,
                expenseLocationNames,
                expenseTypeNames,
              ),
              child: const Icon(Icons.add),
            )
          : null,
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            child: TabBarView(
              children: [
                // Tab 1: Overview
                ListView(
                  key: const Key('dashboard_overview_list'),
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ErrorBanner(
                          message: state.errorMessage!,
                          onDismiss: controller.dismissError,
                        ),
                      ),
                    if (state.isLoading)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(),
                      ),
                    _QuickRangeSelector(
                      selectedRange: state.quickRange,
                      onSelected: (range) => controller.applyQuickRange(range),
                      onPickCustomRange: () =>
                          _pickCustomRange(context, controller, state.range),
                      currentRange: state.range,
                    ),
                    if (notifications.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _NotificationInboxPrompt(
                        totalCount: notifications.length,
                        unreadCount: unreadNotificationCount,
                        onOpenInbox: () =>
                            _scaffoldKey.currentState?.openEndDrawer(),
                      ),
                    ],
                    if (!isMobile) ...[
                      const SizedBox(height: 16),
                      _QuickActions(
                        onAddSale: () =>
                            _openSaleDialog(context, ref, saleLocationNames),
                        onAddExpense: () => _openExpenseDialog(
                          context,
                          ref,
                          expenseLocationNames,
                          expenseTypeNames,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else
                      const SizedBox(height: 16),
                    _SummaryGrid(summary: state.summary),
                    const SizedBox(height: 24),
                    _DashboardCharts(
                      state: state,
                      onChartSelected: controller.selectChart,
                      onTrendPointSelected: controller.highlightTrendPoint,
                      onLocationSelected: controller.highlightLocationEntry,
                      onExpenseSliceSelected: controller.highlightExpenseSlice,
                      onSalesSliceSelected: controller.highlightSalesSlice,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
                // Tab 2: Details
                ListView(
                  key: const Key('dashboard_details_list'),
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ErrorBanner(
                          message: state.errorMessage!,
                          onDismiss: controller.dismissError,
                        ),
                      ),
                    if (state.isLoading)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(),
                      ),
                    if (notifications.isNotEmpty) ...[
                      _NotificationInboxPrompt(
                        totalCount: notifications.length,
                        unreadCount: unreadNotificationCount,
                        onOpenInbox: () =>
                            _scaffoldKey.currentState?.openEndDrawer(),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _ExpenseBreakdownCard(entries: state.expenseBreakdown),
                    const SizedBox(height: 24),
                    _RecentTransactionsCard(transactions: state.transactions),
                    const SizedBox(height: 24),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openNotificationHistory(
    BuildContext context,
    WidgetRef ref,
    DashboardController controller,
  ) {
    return showMissedDayHistoryDialog(context, ref, controller.refresh);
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
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _openSaleDialog(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> locationNames,
  ) async {
    var names = locationNames;
    if (names.isEmpty) {
      await ref.read(salesControllerProvider.notifier).refresh();
      names = ref.read(salesControllerProvider).locationNames;
    }
    if (names.isEmpty) {
      _showPrerequisiteSnack(context, 'Add a location before recording sales.');
      return;
    }
    final controller = ref.read(salesControllerProvider.notifier);
    final result = await showSaleFormDialog(
      context: context,
      locationNames: names,
    );
    if (result == null) {
      return;
    }
    final outcome = await controller.createSale(result);
    final messenger = ScaffoldMessenger.of(context);
    if (outcome.isSuccess) {
      messenger.showSnackBar(const SnackBar(content: Text('Sale recorded.')));
    } else if (outcome.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(outcome.error!)));
    }
  }

  Future<void> _openExpenseDialog(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> locationNames,
    Map<String, String> expenseTypeNames,
  ) async {
    var locations = locationNames;
    var types = expenseTypeNames;
    if (locations.isEmpty || types.isEmpty) {
      await ref.read(expensesControllerProvider.notifier).refresh();
      final latestState = ref.read(expensesControllerProvider);
      locations = latestState.locationNames;
      types = latestState.expenseTypeNames;
    }
    if (locations.isEmpty) {
      _showPrerequisiteSnack(
        context,
        'Add a location before recording expenses.',
      );
      return;
    }
    if (types.isEmpty) {
      _showPrerequisiteSnack(
        context,
        'Set up expense types before recording expenses.',
      );
      return;
    }
    final controller = ref.read(expensesControllerProvider.notifier);
    final result = await showExpenseFormDialog(
      context: context,
      locationNames: locations,
      expenseTypeNames: types,
    );
    if (result == null) {
      return;
    }
    final outcome = await controller.createExpense(result);
    final messenger = ScaffoldMessenger.of(context);
    if (outcome.isSuccess) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Expense recorded.')),
      );
    } else if (outcome.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(outcome.error!)));
    }
  }

  void _showPrerequisiteSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showQuickAddBottomSheet(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> saleLocationNames,
    Map<String, String> expenseLocationNames,
    Map<String, String> expenseTypeNames,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.trending_up),
                title: const Text('Add Sale'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openSaleDialog(context, ref, saleLocationNames);
                },
              ),
              ListTile(
                leading: const Icon(Icons.money_off),
                title: const Text('Add Expense'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openExpenseDialog(
                    context,
                    ref,
                    expenseLocationNames,
                    expenseTypeNames,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleNotificationTap(
    BuildContext context,
    MissedDayNotification notification,
  ) {
    if (notification.missingBoth) {
      _showEntryChoiceSheet(context, notification);
      return;
    }
    if (notification.missingSales) {
      _openQuickEntry(context, const SalesManagementScreen());
    } else {
      _openQuickEntry(context, const ExpensesManagementScreen());
    }
  }

  Future<void> _showEntryChoiceSheet(
    BuildContext context,
    MissedDayNotification notification,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final dateText = _formatNotificationDate(notification.missedDate);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('Missing entries for $dateText'),
                subtitle: const Text('Choose which entry to add'),
              ),
              if (notification.missingSales)
                ListTile(
                  leading: const Icon(Icons.trending_up),
                  title: const Text('Add sale'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openQuickEntry(context, const SalesManagementScreen());
                  },
                ),
              if (notification.missingExpenses)
                ListTile(
                  leading: const Icon(Icons.money_off),
                  title: const Text('Add expense'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openQuickEntry(context, const ExpensesManagementScreen());
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MissedDayNotificationPanel extends StatelessWidget {
  const _MissedDayNotificationPanel({
    required this.notifications,
    required this.onDismissNotification,
    required this.onDismissAll,
    required this.onViewHistory,
    required this.onOpenNotification,
  });

  final List<MissedDayNotification> notifications;
  final ValueChanged<String> onDismissNotification;
  final VoidCallback onDismissAll;
  final VoidCallback onViewHistory;
  final ValueChanged<MissedDayNotification> onOpenNotification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = _summaryLabel();
    return Card(
      color: theme.colorScheme.secondaryContainer.withOpacity(0.6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(summary, style: theme.textTheme.titleMedium),
                ),
                TextButton(
                  onPressed: onViewHistory,
                  child: const Text('VIEW HISTORY'),
                ),
                TextButton(
                  onPressed: onDismissAll,
                  child: const Text('DISMISS ALL'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...notifications.map(
              (notification) => _MissedDayNotificationRow(
                notification: notification,
                onDismiss: onDismissNotification,
                onTap: onOpenNotification,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _summaryLabel() {
    final count = notifications.length;
    final noun = count == 1 ? 'day' : 'days';
    return 'You missed entries for $count $noun.';
  }
}

class _NotificationInboxPrompt extends StatelessWidget {
  const _NotificationInboxPrompt({
    required this.totalCount,
    required this.unreadCount,
    required this.onOpenInbox,
  });

  final int totalCount;
  final int unreadCount;
  final VoidCallback onOpenInbox;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = unreadCount > 0
        ? '$unreadCount new reminder${unreadCount == 1 ? '' : 's'}'
        : '$totalCount reminder${totalCount == 1 ? '' : 's'} awaiting review';
    return Card(
      child: ListTile(
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_outlined),
            if (unreadCount > 0)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        title: const Text('Missed entry reminders'),
        subtitle: Text(label),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onOpenInbox,
      ),
    );
  }
}

class _NotificationDrawer extends StatelessWidget {
  const _NotificationDrawer({
    required this.notifications,
    required this.onDismissNotification,
    required this.onDismissAll,
    required this.onViewHistory,
    required this.onOpenNotification,
  });

  final List<MissedDayNotification> notifications;
  final ValueChanged<String> onDismissNotification;
  final VoidCallback onDismissAll;
  final VoidCallback onViewHistory;
  final ValueChanged<MissedDayNotification> onOpenNotification;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Notification Inbox'),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: notifications.isEmpty
                  ? _NotificationEmptyState(onViewHistory: onViewHistory)
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: _MissedDayNotificationPanel(
                        notifications: notifications,
                        onDismissNotification: onDismissNotification,
                        onDismissAll: onDismissAll,
                        onViewHistory: onViewHistory,
                        onOpenNotification: onOpenNotification,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationEmptyState extends StatelessWidget {
  const _NotificationEmptyState({required this.onViewHistory});

  final VoidCallback onViewHistory;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined, size: 48),
            const SizedBox(height: 12),
            const Text('You are all caught up!'),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onViewHistory,
              child: const Text('VIEW HISTORY'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationInboxButton extends StatelessWidget {
  const _NotificationInboxButton({
    required this.hasUnread,
    required this.onPressed,
  });

  final bool hasUnread;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notification inbox',
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined),
          if (hasUnread)
            Positioned(
              right: 2,
              top: 4,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MissedDayNotificationRow extends StatefulWidget {
  const _MissedDayNotificationRow({
    required this.notification,
    required this.onDismiss,
    required this.onTap,
  });

  final MissedDayNotification notification;
  final ValueChanged<String> onDismiss;
  final ValueChanged<MissedDayNotification> onTap;

  @override
  State<_MissedDayNotificationRow> createState() =>
      _MissedDayNotificationRowState();
}

class _MissedDayNotificationRowState extends State<_MissedDayNotificationRow> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        leading: Icon(
          widget.notification.isDismissed
              ? Icons.done
              : Icons.warning_amber,
          color: widget.notification.isDismissed
              ? theme.colorScheme.primary
              : theme.colorScheme.error,
        ),
        title: Text(
          _formatNotificationDate(widget.notification.missedDate),
          style: theme.textTheme.titleSmall,
        ),
        subtitle: Text(
          _missingDescription(widget.notification),
          style: theme.textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => widget.onDismiss(widget.notification.id),
              child: const Text('DISMISS'),
            ),
            IconButton(
              icon: const Icon(Icons.open_in_new),
              tooltip: 'View details',
              onPressed: () => widget.onTap(widget.notification),
            ),
          ],
        ),
        onExpansionChanged: (_) {},
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (widget.notification.missingSales)
                const Chip(
                  avatar: Icon(Icons.trending_up, size: 16),
                  label: Text('Sales missing'),
                ),
              if (widget.notification.missingExpenses)
                const Chip(
                  avatar: Icon(Icons.money_off, size: 16),
                  label: Text('Expenses missing'),
                ),
              Chip(
                avatar: Icon(
                  widget.notification.isDismissed
                      ? Icons.done
                      : Icons.warning_amber,
                  size: 16,
                ),
                label: Text(
                  widget.notification.isDismissed ? 'Dismissed' : 'Active',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _missingDescription(MissedDayNotification notification) {
    if (notification.missingBoth) {
      return 'Sales and expenses are missing';
    }
    if (notification.missingSales) {
      return 'Sales missing';
    }
    return 'Expenses missing';
  }
}

String _formatNotificationDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final month = months[date.month - 1];
  return '$month ${date.day}, ${date.year}';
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
    final isMobile = PlatformUtils.isMobilePlatform();

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<DashboardQuickRange>(
            initialValue: selectedRange,
            decoration: const InputDecoration(
              labelText: 'Time Period',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            ),
            isExpanded: true,
            items: DashboardQuickRange.values.map((range) {
              return DropdownMenuItem<DashboardQuickRange>(
                value: range,
                child: Text(_labelForRange(range)),
              );
            }).toList(),
            onChanged: (range) {
              if (range != null) {
                if (range == DashboardQuickRange.custom) {
                  onPickCustomRange();
                } else {
                  onSelected(range);
                }
              }
            },
          ),
          const SizedBox(height: 8),
          Text(
            _formatRange(currentRange),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
    }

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
    final isMobile = PlatformUtils.isMobilePlatform();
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
        if (isMobile) {
          // Mobile: 2x3 grid (2 columns, 3 rows) to fit all 5 cards
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cards.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1, // More square-like for mobile
            ),
            itemBuilder: (context, index) => _SummaryCard(entry: cards[index]),
          );
        }

        // Desktop: Keep existing responsive grid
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

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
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
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(entry.subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _DashboardCharts extends StatelessWidget {
  const _DashboardCharts({
    required this.state,
    required this.onChartSelected,
    required this.onTrendPointSelected,
    required this.onLocationSelected,
    required this.onExpenseSliceSelected,
    required this.onSalesSliceSelected,
  });

  final DashboardState state;
  final ValueChanged<DashboardChartType> onChartSelected;
  final ValueChanged<SalesExpenseTrendPoint?> onTrendPointSelected;
  final ValueChanged<LocationProfitChartEntry?> onLocationSelected;
  final ValueChanged<CategoryBreakdownSlice?> onExpenseSliceSelected;
  final ValueChanged<CategoryBreakdownSlice?> onSalesSliceSelected;

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobilePlatform();
    final theme = Theme.of(context);
    final chart = _buildChart();
    final summaryRows = _buildSummaryRows();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Analytics', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (isMobile)
              DropdownButtonFormField<DashboardChartType>(
                initialValue: state.selectedChart,
                decoration: const InputDecoration(
                  labelText: 'Chart Type',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                ),
                isExpanded: true,
                items: DashboardChartType.values.map((type) {
                  return DropdownMenuItem<DashboardChartType>(
                    value: type,
                    child: Text(_labelFor(type)),
                  );
                }).toList(),
                onChanged: (type) {
                  if (type != null) {
                    onChartSelected(type);
                  }
                },
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DashboardChartType.values
                    .map(
                      (type) => ChoiceChip(
                        label: Text(_labelFor(type)),
                        selected: state.selectedChart == type,
                        onSelected: (_) => onChartSelected(type),
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: chart,
            ),
            const SizedBox(height: 16),
            _ChartSummaryTable(rows: summaryRows),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    switch (state.selectedChart) {
      case DashboardChartType.salesVsExpenses:
        return SalesExpenseLineChart(
          key: const ValueKey('sales-expense-chart'),
          points: state.chartData.salesExpenseTrend,
          onPointSelected: onTrendPointSelected,
        );
      case DashboardChartType.profitByLocation:
        return ProfitByLocationBarChart(
          key: const ValueKey('location-profit-chart'),
          entries: state.chartData.locationProfits,
          onBarSelected: onLocationSelected,
        );
      case DashboardChartType.expenseBreakdown:
        return ExpenseBreakdownPieChart(
          key: const ValueKey('expense-breakdown-chart'),
          slices: state.chartData.expenseBreakdown,
          onSliceSelected: onExpenseSliceSelected,
        );
      case DashboardChartType.salesBreakdown:
        return SalesBreakdownPieChart(
          key: const ValueKey('sales-breakdown-chart'),
          slices: state.chartData.salesBreakdown,
          onSliceSelected: onSalesSliceSelected,
        );
    }
  }

  List<_ChartSummaryRow> _buildSummaryRows() {
    switch (state.selectedChart) {
      case DashboardChartType.salesVsExpenses:
        final data = state.chartData;
        final highlight = state.highlightedTrendPoint;
        final rows = <_ChartSummaryRow>[
          _ChartSummaryRow(
            label: 'Total Sales',
            value: _formatCurrency(data.totalSales),
          ),
          _ChartSummaryRow(
            label: 'Total Expenses',
            value: _formatCurrency(data.totalExpenses),
          ),
          _ChartSummaryRow(
            label: 'Net Profit',
            value: _formatCurrency(data.netProfit),
          ),
        ];
        if (highlight != null) {
          rows.insert(
            0,
            _ChartSummaryRow(
              label: 'Selected ${_formatDate(highlight.date)}',
              value: 'Sales ${_formatCurrency(highlight.totalSales)}',
              secondary:
                  'Expenses ${_formatCurrency(highlight.totalExpenses)} · '
                  'Profit ${_formatCurrency(highlight.profit)}',
            ),
          );
        }
        return rows;
      case DashboardChartType.profitByLocation:
        final entries = state.chartData.locationProfits;
        final target =
            state.highlightedLocationEntry ??
            (entries.isNotEmpty ? entries.first : null);
        final rows = <_ChartSummaryRow>[];
        if (target != null) {
          rows.add(
            _ChartSummaryRow(
              label: state.highlightedLocationEntry != null
                  ? 'Selected Location'
                  : 'Top Location',
              value:
                  '${target.locationName}: ${_formatCurrency(target.netProfit)}',
              secondary:
                  'Sales ${_formatCurrency(target.totalSales)} · '
                  'Expenses ${_formatCurrency(target.totalExpenses)}',
            ),
          );
        }
        rows.add(
          _ChartSummaryRow(
            label: 'Locations Tracked',
            value: entries.length.toString(),
          ),
        );
        return rows;
      case DashboardChartType.expenseBreakdown:
      case DashboardChartType.salesBreakdown:
        final isExpense =
            state.selectedChart == DashboardChartType.expenseBreakdown;
        final slices = isExpense
            ? state.chartData.expenseBreakdown
            : state.chartData.salesBreakdown;
        final total = isExpense
            ? state.chartData.totalExpenses
            : state.chartData.totalSales;
        final highlight = isExpense
            ? state.highlightedExpenseSlice
            : state.highlightedSalesSlice;
        final fallback = slices.isNotEmpty ? slices.first : null;
        final target = highlight ?? fallback;
        final rows = <_ChartSummaryRow>[];
        if (target != null) {
          final percentage = total == 0 ? 0 : (target.amount / total) * 100;
          rows.add(
            _ChartSummaryRow(
              label: state.selectedChart == DashboardChartType.expenseBreakdown
                  ? 'Top Expense'
                  : 'Top Category',
              value: '${target.label}: ${_formatCurrency(target.amount)}',
              secondary: '${percentage.toStringAsFixed(1)}% of total',
            ),
          );
        }
        rows.add(
          _ChartSummaryRow(
            label: 'Categories',
            value: slices.length.toString(),
          ),
        );
        rows.add(
          _ChartSummaryRow(label: 'Total', value: _formatCurrency(total)),
        );
        return rows;
    }
  }

  String _labelFor(DashboardChartType type) {
    switch (type) {
      case DashboardChartType.salesVsExpenses:
        return 'Sales vs Expenses';
      case DashboardChartType.profitByLocation:
        return 'Profit by Location';
      case DashboardChartType.expenseBreakdown:
        return 'Expense Breakdown';
      case DashboardChartType.salesBreakdown:
        return 'Sales by Category';
    }
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class _ChartSummaryTable extends StatelessWidget {
  const _ChartSummaryTable({required this.rows});

  final List<_ChartSummaryRow> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Text('No data available for the selected chart.');
    }
    final theme = Theme.of(context);
    return Table(
      columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: rows
          .map(
            (row) => TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  child: Text(
                    row.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.value, style: theme.textTheme.bodyMedium),
                      if (row.secondary != null)
                        Text(
                          row.secondary!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color
                                ?.withOpacity(0.7),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }
}

class _ChartSummaryRow {
  const _ChartSummaryRow({
    required this.label,
    required this.value,
    this.secondary,
  });

  final String label;
  final String value;
  final String? secondary;
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onAddSale, required this.onAddExpense});

  final Future<void> Function()? onAddSale;
  final Future<void> Function()? onAddExpense;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        FilledButton.icon(
          icon: const Icon(Icons.trending_up),
          label: const Text('Add Sale'),
          onPressed: onAddSale == null ? null : () => onAddSale!(),
        ),
        FilledButton.icon(
          icon: const Icon(Icons.money_off),
          label: const Text('Add Expense'),
          onPressed: onAddExpense == null ? null : () => onAddExpense!(),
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
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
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
      actions: [TextButton(onPressed: onDismiss, child: const Text('DISMISS'))],
    );
  }
}
