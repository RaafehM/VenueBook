# Development Environment Setup

This guide covers setting up the development environment for VenueBooks on Windows and macOS.

## Prerequisites

### Required Software

1. **Flutter SDK 3.x**
   - Download from [flutter.dev](https://flutter.dev/docs/get-started/install)
   - Verify installation: `flutter --version`
   - Ensure Flutter 3.x or higher

2. **Dart SDK** (included with Flutter)
   - Verify: `dart --version`

3. **Platform-Specific Requirements**

   **Windows:**
   - Windows 10 or higher
   - Visual Studio 2022 with "Desktop development with C++" workload
   - Windows SDK

   **macOS:**
   - macOS 10.14 or higher
   - Xcode (latest stable version)
   - CocoaPods: `sudo gem install cocoapods`

## Flutter Setup

### 1. Install Flutter

```bash
# Clone Flutter repository
git clone https://github.com/flutter/flutter.git -b stable
export PATH="$PATH:`pwd`/flutter/bin"  # Add to PATH permanently
```

### 2. Verify Installation

```bash
flutter doctor
```

Resolve any issues reported by `flutter doctor`.

### 3. Enable Desktop Platforms

```bash
# Enable Windows desktop
flutter config --enable-windows-desktop

# Enable macOS desktop
flutter config --enable-macos-desktop
```

## Project Setup

### 1. Clone Repository

```bash
git clone <repository-url>
cd VenueBook
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Verify Platform Support

```bash
# Check available platforms
flutter devices

# Should show:
# - Windows (desktop)
# - macOS (desktop)
# - Chrome (web) - for testing only
```

## Core Dependencies

### Required Packages

Add to `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Database
  sqflite: ^2.3.0
  path_provider: ^2.1.1
  path: ^1.8.3
  
  # State Management (choose one)
  flutter_riverpod: ^2.4.9  # OR
  # flutter_bloc: ^8.1.3
  
  # Charts
  fl_chart: ^0.65.0
  
  # Optional: Google Drive Sync
  google_sign_in: ^6.1.6
  googleapis: ^11.0.0
```

### Install Dependencies

```bash
flutter pub get
```

## SQLite Configuration

### sqflite Setup

The `sqflite` package works on Windows, macOS, Android, and iOS without additional configuration.

### Database Initialization

Create database helper:

```dart
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class DatabaseHelper {
  static Database? _database;
  
  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }
  
  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final dbFile = path.join(dbPath, 'venuebook.db');
    return await openDatabase(dbFile, version: 1, onCreate: _onCreate);
  }
  
  static Future<void> _onCreate(Database db, int version) async {
    // Create tables (see tech_specs.md section 4.1)
  }
}
```

## State Management Setup

### Option 1: Riverpod

```dart
// main.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runApp(
    const ProviderScope(
      child: VenueBookApp(),
    ),
  );
}
```

### Option 2: Bloc

```dart
// main.dart
import 'package:flutter_bloc/flutter_bloc.dart';

void main() {
  runApp(VenueBookApp());
}
```

## Google Drive API Setup (Optional)

### 1. Create Google Cloud Project

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create new project: "VenueBooks"
3. Enable Google Drive API

### 2. Create OAuth 2.0 Credentials

1. Navigate to "APIs & Services" > "Credentials"
2. Create OAuth 2.0 Client ID
3. Download credentials JSON

### 3. Configure in App

```dart
// lib/config/google_drive_config.dart
class GoogleDriveConfig {
  static const String clientId = 'YOUR_CLIENT_ID';
  static const String clientSecret = 'YOUR_CLIENT_SECRET';
}
```

**Note:** Store credentials securely, never commit to repository.

## Platform-Specific Configuration

### Windows

No additional configuration needed. Flutter handles Windows desktop automatically.

### macOS

1. **Code Signing (Optional)**
   - For distribution, configure code signing in Xcode
   - For development, unsigned builds work fine

2. **Entitlements**
   - Create `macos/Runner/DebugProfile.entitlements`
   - Add required permissions if needed

## Development Tools

### Recommended IDE

- **VS Code** with Flutter extension
- **Android Studio** with Flutter plugin
- **IntelliJ IDEA** with Flutter plugin

### VS Code Extensions

- Flutter
- Dart
- Error Lens
- GitLens

## Running the App

### Windows

```bash
flutter run -d windows
```

### macOS

```bash
flutter run -d macos
```

### Build for Release

**Windows:**
```bash
flutter build windows --release
# Output: build/windows/runner/Release/venuebook.exe
```

**macOS:**
```bash
flutter build macos --release
# Output: build/macos/Build/Products/Release/venuebook.app
```

## Troubleshooting

### Common Issues

1. **Flutter doctor shows errors**
   - Follow specific instructions from `flutter doctor`
   - Install missing dependencies

2. **Database not found**
   - Check path_provider permissions
   - Verify database initialization

3. **Platform not available**
   - Run `flutter config --enable-<platform>-desktop`
   - Restart IDE

4. **Build failures**
   - Clean build: `flutter clean && flutter pub get`
   - Check platform-specific requirements

## Next Steps

- [Development Workflow](workflow.md) - Git workflow and development process
- [Code Style Guide](code-style.md) - Coding standards and conventions
- [Architecture Overview](../../architecture/overview.md) - System architecture

