# Code Style Guide

This guide defines coding standards and conventions for VenueBooks to ensure consistency, maintainability, and platform compatibility.

## Dart/Flutter Style

### Follow Official Guidelines

- **Dart Style Guide:** [dart.dev/guides/language/effective-dart/style](https://dart.dev/guides/language/effective-dart/style)
- **Flutter Style Guide:** [flutter.dev/docs/development/ui/widgets-intro](https://flutter.dev/docs/development/ui/widgets-intro)

### Key Rules

1. **Use `dart format`** before committing
2. **Maximum line length:** 80 characters (soft limit, 100 hard limit)
3. **Use trailing commas** in multi-line lists/maps
4. **Prefer `final` over `var`** when possible
5. **Use `const` constructors** when possible

## File Organization

### Directory Structure

```
lib/
├── main.dart
├── presentation/
│   ├── screens/
│   │   ├── dashboard/
│   │   ├── sales/
│   │   ├── expenses/
│   │   └── locations/
│   ├── widgets/
│   │   ├── common/
│   │   └── forms/
│   └── navigation/
├── application/
│   ├── use_cases/
│   │   ├── location_use_cases.dart
│   │   ├── sale_use_cases.dart
│   │   └── expense_use_cases.dart
│   └── services/
│       ├── profit_calculator.dart
│       └── notification_service.dart
├── domain/
│   ├── entities/
│   │   ├── location.dart
│   │   ├── sale.dart
│   │   └── expense.dart
│   └── repositories/
│       ├── location_repository.dart
│       └── sale_repository.dart
└── infrastructure/
    ├── database/
    │   ├── database_helper.dart
    │   └── migrations/
    ├── sync/
    │   └── google_drive_sync.dart
    └── storage/
        └── file_storage.dart
```

### File Naming

- **Files:** `snake_case.dart`
- **Classes:** `PascalCase`
- **Variables/Functions:** `camelCase`
- **Constants:** `lowerCamelCase` or `UPPER_SNAKE_CASE`

### Example

```dart
// File: lib/domain/entities/location.dart
class Location {
  final String id;
  final String name;
  final String? description;
  final DateTime createdAt;
  
  const Location({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
  });
}
```

## Naming Conventions

### Classes

```dart
// Entity
class Location { }

// Use Case
class CreateLocationUseCase { }

// Repository Interface
abstract class LocationRepository { }

// Repository Implementation
class SqliteLocationRepository implements LocationRepository { }

// Service
class ProfitCalculatorService { }
```

### Variables and Functions

```dart
// Variables
final locationName = 'Café Downtown';
final totalSales = 5000.0;
final isActive = true;

// Functions
Future<List<Location>> getLocations() async { }
void calculateProfit() { }
bool isValidAmount(double amount) { }
```

### Constants

```dart
// Class constants
class AppConstants {
  static const String defaultCurrency = 'AED';
  static const int maxDescriptionLength = 500;
}

// Top-level constants
const int maxRetryAttempts = 3;
const Duration syncInterval = Duration(hours: 24);
```

## Platform Abstraction Patterns

### File Paths

**❌ Bad:**
```dart
final path = '/Users/username/data/venuebook.db';  // macOS-specific
final path = 'C:\\Users\\username\\data\\venuebook.db';  // Windows-specific
```

**✅ Good:**
```dart
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

final directory = await getApplicationDocumentsDirectory();
final dbPath = path.join(directory.path, 'venuebook.db');
```

### Platform Detection

**❌ Bad:**
```dart
if (Platform.isWindows) {
  // Windows-specific code in business logic
}
```

**✅ Good:**
```dart
// In infrastructure layer
import 'dart:io' show Platform;

class PlatformHelper {
  static String getDatabasePath() {
    // Platform-specific implementation
  }
}

// In application/domain layers - platform-agnostic
final dbPath = PlatformHelper.getDatabasePath();
```

### UI Layouts

**❌ Bad:**
```dart
Container(
  width: 1920,  // Hardcoded desktop size
  height: 1080,
)
```

**✅ Good:**
```dart
LayoutBuilder(
  builder: (context, constraints) {
    return Container(
      width: constraints.maxWidth * 0.8,
      height: constraints.maxHeight * 0.6,
    );
  },
)
```

## Database Access Patterns

### Repository Pattern

**Interface (Domain Layer):**
```dart
// lib/domain/repositories/location_repository.dart
abstract class LocationRepository {
  Future<List<Location>> getAllLocations();
  Future<Location> getLocationById(String id);
  Future<void> createLocation(Location location);
  Future<void> updateLocation(Location location);
  Future<void> deleteLocation(String id);
}
```

**Implementation (Infrastructure Layer):**
```dart
// lib/infrastructure/database/sqlite_location_repository.dart
class SqliteLocationRepository implements LocationRepository {
  final Database database;
  
  SqliteLocationRepository(this.database);
  
  @override
  Future<List<Location>> getAllLocations() async {
    final maps = await database.query('locations');
    return maps.map((map) => Location.fromMap(map)).toList();
  }
  
  // ... other methods
}
```

### Use Case Pattern

```dart
// lib/application/use_cases/location_use_cases.dart
class CreateLocationUseCase {
  final LocationRepository repository;
  
  CreateLocationUseCase(this.repository);
  
  Future<Result<Location>> execute({
    required String name,
    String? description,
    required List<OwnershipShare> shares,
  }) async {
    // Validation
    if (name.isEmpty) {
      return Result.error('Location name is required');
    }
    
    if (!_validateOwnershipShares(shares)) {
      return Result.error('Ownership shares must total 100%');
    }
    
    // Business logic
    final location = Location(
      id: generateId(),
      name: name,
      description: description,
      createdAt: DateTime.now(),
    );
    
    // Persistence
    await repository.createLocation(location);
    await repository.createOwnershipShares(location.id, shares);
    
    return Result.success(location);
  }
}
```

## State Management Patterns

### Riverpod Example

```dart
// Provider definition
final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteLocationRepository(database);
});

final locationsProvider = FutureProvider<List<Location>>((ref) async {
  final repository = ref.watch(locationRepositoryProvider);
  return await repository.getAllLocations();
});

// Usage in widget
class LocationsScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationsAsync = ref.watch(locationsProvider);
    
    return locationsAsync.when(
      data: (locations) => LocationsList(locations: locations),
      loading: () => CircularProgressIndicator(),
      error: (error, stack) => ErrorWidget(error),
    );
  }
}
```

## Error Handling

### Result Pattern

```dart
class Result<T> {
  final T? data;
  final String? error;
  final bool isSuccess;
  
  Result.success(this.data) 
    : error = null, 
      isSuccess = true;
  
  Result.error(this.error) 
    : data = null, 
      isSuccess = false;
}

// Usage
Future<Result<Location>> createLocation(String name) async {
  try {
    final location = await repository.createLocation(name);
    return Result.success(location);
  } catch (e) {
    return Result.error('Failed to create location: $e');
  }
}
```

## Documentation

### Code Comments

```dart
/// Calculates the profit for a given date range.
/// 
/// [startDate] and [endDate] define the period for calculation.
/// Returns the net profit after subtracting expenses and withdrawals.
/// 
/// Throws [ArgumentError] if startDate is after endDate.
Future<double> calculateProfit({
  required DateTime startDate,
  required DateTime endDate,
}) async {
  // Implementation
}
```

### Documentation Comments

- Use `///` for public APIs
- Use `//` for implementation details
- Document complex business logic
- Include parameter and return descriptions

## Testing Patterns

### Unit Test Structure

```dart
// test/application/use_cases/location_use_cases_test.dart
void main() {
  group('CreateLocationUseCase', () {
    late CreateLocationUseCase useCase;
    late MockLocationRepository repository;
    
    setUp(() {
      repository = MockLocationRepository();
      useCase = CreateLocationUseCase(repository);
    });
    
    test('should create location with valid data', () async {
      // Arrange
      final name = 'Café Downtown';
      final shares = [OwnershipShare(owner: 'Owner A', percentage: 100)];
      
      // Act
      final result = await useCase.execute(name: name, shares: shares);
      
      // Assert
      expect(result.isSuccess, true);
      expect(result.data?.name, name);
    });
  });
}
```

## Code Review Checklist

- [ ] Follows Dart/Flutter style guide
- [ ] Uses platform abstraction (path_provider, etc.)
- [ ] No hardcoded platform-specific code
- [ ] Proper error handling
- [ ] Tests written and passing
- [ ] Documentation comments for public APIs
- [ ] Follows Clean Architecture layers

## References

- [Dart Style Guide](https://dart.dev/guides/language/effective-dart/style)
- [Flutter Style Guide](https://flutter.dev/docs/development/ui/widgets-intro)
- [Architecture Overview](../../architecture/overview.md)
- [Development Workflow](workflow.md)

