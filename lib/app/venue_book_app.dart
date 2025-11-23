import 'package:flutter/material.dart';
import 'package:venuebook/presentation/screens/shell/shell_screen.dart';

/// Root widget that wires shared application-level configuration.
class VenueBookApp extends StatelessWidget {
  const VenueBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VenueBooks',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const ShellScreen(),
    );
  }
}
