import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_management_screen.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/owner_withdrawal_controller.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_controller.dart';
import 'package:venuebook/presentation/screens/expense_breakdown/expense_breakdown_controller.dart';
import 'package:venuebook/presentation/screens/expense_breakdown/expense_breakdown_screen.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_management_screen.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_controller.dart';
import 'package:venuebook/presentation/screens/locations/location_management_screen.dart';
import 'package:venuebook/presentation/screens/locations/location_controller.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_controller.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_screen.dart';
import 'package:venuebook/presentation/screens/profit_analysis/profit_analysis_controller.dart';
import 'package:venuebook/presentation/screens/profit_analysis/profit_analysis_screen.dart';
import 'package:venuebook/presentation/screens/sales/sales_management_screen.dart';
import 'package:venuebook/presentation/screens/sales/sales_controller.dart';
import 'package:venuebook/presentation/screens/settings/settings_screen.dart';
import 'package:venuebook/presentation/screens/settings/backup_controller.dart';

class _NavigationItem {
  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Root shell that hosts the primary screens via a navigation scaffold.
class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({
    super.key,
    this.overridePages,
    this.onIndexSelectedOverride,
  }) : assert(
          overridePages == null ||
              overridePages.length == _navigationItems.length,
          'overridePages must contain ${_navigationItems.length} entries.',
        );

  @visibleForTesting
  final List<Widget>? overridePages;

  @visibleForTesting
  final void Function(int index)? onIndexSelectedOverride;

  @visibleForTesting
  static int get destinationCount => _navigationItems.length;

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  int _index = 0;
  final GlobalKey<ScaffoldState> _mobileScaffoldKey =
      GlobalKey<ScaffoldState>();

  List<Widget> get _pages => widget.overridePages ?? _defaultPages;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 900;
        final content = SafeArea(
          child: IndexedStack(
            index: _index,
            children: _pages,
          ),
        );

        if (isCompact) {
          return Scaffold(
            key: _mobileScaffoldKey,
            drawer: _MobileNavigationDrawer(
              selectedIndex: _index,
              onDestinationSelected: (value) {
                Navigator.of(context).pop();
                _handleDestinationSelected(value);
              },
            ),
            body: Stack(
              children: [
                content,
                Positioned(
                  top: 12,
                  left: 12,
                  child: SafeArea(
                    child: Material(
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withOpacity(0.9),
                      shape: const CircleBorder(),
                      elevation: 2,
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        tooltip: 'Open navigation',
                        icon: const Icon(Icons.menu),
                        onPressed: () =>
                            _mobileScaffoldKey.currentState?.openDrawer(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _handleDestinationSelected,
                labelType: NavigationRailLabelType.selected,
                destinations: _navigationItems
                    .map(
                      (item) => NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.label),
                      ),
                    )
                    .toList(growable: false),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          ),
        );
      },
    );
  }

  void _handleDestinationSelected(int value) {
    if (_index != value) {
      setState(() {
        _index = value;
      });
    }
    _triggerRefreshForIndex(value);
  }

  void _triggerRefreshForIndex(int index) {
    final overrideCallback = widget.onIndexSelectedOverride;
    if (overrideCallback != null) {
      overrideCallback(index);
      return;
    }
    switch (index) {
      case 0:
        ref.read(dashboardControllerProvider.notifier).refresh();
        break;
      case 1:
        ref.read(locationControllerProvider.notifier).refresh();
        break;
      case 2:
        ref.read(locationReportControllerProvider(null).notifier).refresh();
        break;
      case 3:
        ref.read(profitAnalysisControllerProvider.notifier).refresh();
        break;
      case 4:
        ref.read(salesControllerProvider.notifier).refresh();
        break;
      case 5:
        ref.read(expensesControllerProvider.notifier).refresh();
        break;
      case 6:
        ref.read(expenseBreakdownControllerProvider.notifier).refresh();
        break;
      case 7:
        ref.read(accountOwnersControllerProvider.notifier).refresh();
        ref.read(ownerWithdrawalsControllerProvider.notifier).refresh();
        break;
      case 8:
        ref.read(backupControllerProvider.notifier).refresh();
        break;
    }
  }
}

class _MobileNavigationDrawer extends StatelessWidget {
  const _MobileNavigationDrawer({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: _navigationItems.length,
          itemBuilder: (context, index) {
            final item = _navigationItems[index];
            return ListTile(
              leading: Icon(item.icon),
              title: Text(item.label),
              selected: selectedIndex == index,
              onTap: () => onDestinationSelected(index),
            );
          },
        ),
      ),
    );
  }
}

const List<_NavigationItem> _navigationItems = [
  _NavigationItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  _NavigationItem(
    label: 'Locations',
    icon: Icons.store_outlined,
    selectedIcon: Icons.store,
  ),
  _NavigationItem(
    label: 'Location Reports',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights,
  ),
  _NavigationItem(
    label: 'Profit Analysis',
    icon: Icons.stacked_bar_chart_outlined,
    selectedIcon: Icons.stacked_bar_chart,
  ),
  _NavigationItem(
    label: 'Sales',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
  ),
  _NavigationItem(
    label: 'Expenses',
    icon: Icons.money_off_outlined,
    selectedIcon: Icons.money_off,
  ),
  _NavigationItem(
    label: 'Breakdown',
    icon: Icons.pie_chart_outline,
    selectedIcon: Icons.pie_chart,
  ),
  _NavigationItem(
    label: 'Owners',
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet,
  ),
  _NavigationItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
  ),
];

const List<Widget> _defaultPages = [
  DashboardScreen(),
  LocationManagementScreen(),
  LocationReportScreen(),
  ProfitAnalysisScreen(),
  SalesManagementScreen(),
  ExpensesManagementScreen(),
  ExpenseBreakdownScreen(),
  AccountOwnerManagementScreen(),
  SettingsScreen(),
];
