import 'package:flutter/material.dart';
import 'package:venuebook/presentation/screens/locations/location_management_screen.dart';

/// Root shell that hosts the current active feature screen. As more sections are
/// implemented (sales, expenses, dashboard, etc.) this shell will evolve into a
/// multi-destination navigation scaffold.
class ShellScreen extends StatelessWidget {
  const ShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LocationManagementScreen();
  }
}
