import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/app/venue_book_app.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/infrastructure/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await AppDatabase.instance.database;
  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: const VenueBookApp(),
    ),
  );
}
