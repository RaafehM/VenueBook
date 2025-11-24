import 'package:flutter/material.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_management_screen.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:venuebook/presentation/screens/expenses/expenses_management_screen.dart';
import 'package:venuebook/presentation/screens/locations/location_management_screen.dart';
import 'package:venuebook/presentation/screens/sales/sales_management_screen.dart';
import 'package:venuebook/presentation/screens/settings/settings_screen.dart';

/// Root shell that hosts the primary Phase 1 screens via a navigation scaffold.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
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
                SalesManagementScreen(),
                ExpensesManagementScreen(),
                AccountOwnerManagementScreen(),
                SettingsScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
