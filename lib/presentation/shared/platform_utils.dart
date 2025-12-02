import 'dart:io';

import 'package:flutter/foundation.dart';

/// Utility class for platform detection and screen size categorization.
///
/// Provides helper methods to determine if the app is running on mobile
/// (iOS/Android) or desktop (Windows/macOS) platforms, and to categorize
/// screen sizes for responsive layouts.
class PlatformUtils {
  PlatformUtils._();

  /// Returns true if running on a mobile platform (iOS or Android).
  static bool isMobile() {
    if (kIsWeb) return false;
    return Platform.isIOS || Platform.isAndroid;
  }

  /// Returns true if running on a desktop platform (Windows or macOS).
  static bool isDesktop() {
    if (kIsWeb) return false;
    return Platform.isWindows || Platform.isMacOS;
  }

  /// Returns true if running on a mobile platform.
  ///
  /// Alias for [isMobile] for consistency with naming conventions.
  static bool isMobilePlatform() => isMobile();

  /// Returns true if running on iOS.
  static bool isIOS() {
    if (kIsWeb) return false;
    return Platform.isIOS;
  }

  /// Returns true if running on Android.
  static bool isAndroid() {
    if (kIsWeb) return false;
    return Platform.isAndroid;
  }

  /// Returns true if running on Windows.
  static bool isWindows() {
    if (kIsWeb) return false;
    return Platform.isWindows;
  }

  /// Returns true if running on macOS.
  static bool isMacOS() {
    if (kIsWeb) return false;
    return Platform.isMacOS;
  }

  /// Returns true if the screen width suggests a tablet-sized device.
  ///
  /// Uses a threshold of 600dp as the minimum width for tablets.
  static bool isTablet(double width) => width >= 600;

  /// Returns true if the screen width suggests a phone-sized device.
  ///
  /// Uses a threshold of 600dp - anything below is considered a phone.
  static bool isPhone(double width) => width < 600;
}

