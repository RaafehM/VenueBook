import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/app/venue_book_app.dart';
import 'package:venuebook/infrastructure/backup/sqlite_backup_service.dart';
import 'package:venuebook/infrastructure/database/app_database.dart';

/// Widget that loads the database asynchronously and shows a loading screen
/// while initialization is in progress.
///
/// This prevents blocking the main thread during database operations,
/// including schema creation and migrations.
/// Database loading is deferred until after the first frame to ensure
/// smooth initial rendering.
class DatabaseLoader extends StatefulWidget {
  const DatabaseLoader({super.key});

  @override
  State<DatabaseLoader> createState() => _DatabaseLoaderState();
}

class _DatabaseLoaderState extends State<DatabaseLoader> {
  sqflite.Database? _database;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Defer database loading until after first frame renders
    // This ensures the loading screen appears immediately without blocking
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _loadDatabase();
    });
  }

  Future<void> _loadDatabase() async {
    try {
      // Create database future here, after first frame
      final database = await AppDatabase.instance.database;
      
      // Ensure backup directory exists on app opening
      // This handles both first installation and cases where directory was deleted
      try {
        final backupService = SqliteBackupService(database: database);
        await backupService.ensureBackupDirectory();
      } catch (_) {
        // Silently fail - backup directory creation is not critical for app startup
        // The directory will be created when needed during backup operations
      }
      
      if (mounted) {
        // Add a small delay to allow current frame to complete
        // before building the heavy VenueBookApp widget tree
        await Future.delayed(const Duration(milliseconds: 16));
        if (mounted) {
          setState(() {
            _database = database;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      // Simplified loading screen with hardcoded styles to avoid Theme overhead
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
                const Text(
                  'Initializing database...',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      // Simplified error screen with hardcoded styles
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Database initialization failed',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _error = null;
                        _isLoading = true;
                      });
                      _loadDatabase();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Database is ready, provide it via ProviderScope and show the app
    // Create VenueBookApp here, inside the ProviderScope with database override
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(_database!),
      ],
      child: const VenueBookApp(),
    );
  }
}

