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

/// Root shell that hosts the primary Phase 1 screens via a navigation scaffold.
class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (value) {
              setState(() {
                _index = value;
              });
              _triggerRefreshForIndex(value);
            },
            labelType: NavigationRailLabelType.selected,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.store_outlined),
                selectedIcon: Icon(Icons.store),
                label: Text('Locations'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights),
                label: Text('Location Reports'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.stacked_bar_chart_outlined),
                selectedIcon: Icon(Icons.stacked_bar_chart),
                label: Text('Profit Analysis'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: Text('Sales'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.money_off_outlined),
                selectedIcon: Icon(Icons.money_off),
                label: Text('Expenses'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.pie_chart_outline),
                selectedIcon: Icon(Icons.pie_chart),
                label: Text('Breakdown'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet),
                label: Text('Owners'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: Text('Settings'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: const [
                DashboardScreen(),
                LocationManagementScreen(),
                LocationReportScreen(),
                ProfitAnalysisScreen(),
                SalesManagementScreen(),
                ExpensesManagementScreen(),
                ExpenseBreakdownScreen(),
                AccountOwnerManagementScreen(),
                SettingsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _triggerRefreshForIndex(int index) {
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
