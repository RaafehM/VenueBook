import 'dart:developer' as developer;

/// Lightweight logging helper used across application layer components.
class AppLogger {
  const AppLogger._();

  static void info(String message, {String name = 'VenueBook'}) {
    developer.log(message, level: 800, name: name);
  }

  static void warning(String message, {String name = 'VenueBook'}) {
    developer.log(message, level: 900, name: name);
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String name = 'VenueBook',
  }) {
    developer.log(
      message,
      level: 1000,
      name: name,
      error: error,
      stackTrace: stackTrace,
    );
  }
}

