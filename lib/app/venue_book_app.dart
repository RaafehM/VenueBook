import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/theme_providers.dart';
import 'package:venuebook/domain/entities/theme_preference.dart';
import 'package:venuebook/presentation/screens/shell/shell_screen.dart';

/// Root widget that wires shared application-level configuration.
class VenueBookApp extends ConsumerWidget {
  const VenueBookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themePreference = ref.watch(themeControllerProvider);
    return MaterialApp(
      title: 'VenueBooks',
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _mapThemeMode(themePreference),
      home: const ShellScreen(),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.teal,
        brightness: brightness,
      ),
      useMaterial3: true,
    );
  }

  ThemeMode _mapThemeMode(ThemePreference preference) {
    switch (preference) {
      case ThemePreference.system:
        return ThemeMode.system;
      case ThemePreference.light:
        return ThemeMode.light;
      case ThemePreference.dark:
        return ThemeMode.dark;
    }
  }
}
