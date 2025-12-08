import 'package:flutter/material.dart';
import 'package:venuebook/app/database_loader.dart';

import 'dart:async';
import 'package:venuebook/application/services/app_logger.dart';

Future<void> main() async {
  runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    
    // Initialize file logger
    await AppLogger.init();

    // Catch Flutter errors
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      AppLogger.error(
        'Flutter Error: ${details.exception}',
        error: details.exception,
        stackTrace: details.stack,
      );
    };

    // Don't start database initialization here - let DatabaseLoader handle it
    // after the first frame renders to avoid blocking the main thread
    runApp(const DatabaseLoader());
  }, (error, stack) {
    // Catch Dart errors
    AppLogger.error(
      'Uncaught Dart Error: $error',
      error: error,
      stackTrace: stack,
    );
  });
}
