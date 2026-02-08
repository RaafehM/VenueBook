import 'package:venuebook/infrastructure/logging/file_logging_service.dart';

/// Lightweight logging helper used across application layer components.
class AppLogger {
  const AppLogger._();

  static Future<void> init() async {
    await FileLoggingService().init();
  }

  static void info(String message, {String name = 'VenueBook'}) {
    FileLoggingService().logInfo('[$name] $message');
  }

  static void warning(String message, {String name = 'VenueBook'}) {
    FileLoggingService().logWarning('[$name] $message');
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String name = 'VenueBook',
  }) {
    FileLoggingService().logError(
      '[$name] $message',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

