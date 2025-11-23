# Unit Testing Guide

This guide outlines testing requirements, patterns, and best practices for VenueBooks based on the technical specification.

## Core Testing Principles

**All developers must follow these fundamental testing principles:**

### 1. Test Correctness, Not Implementation
- ✅ **DO:** Test that the function produces the correct output for given inputs
- ❌ **DON'T:** Test internal implementation details (e.g., which methods were called, variable values)
- **Example:** Test that `calculateProfit(5000, 1200)` returns `3800`, not that it calls `subtract()` internally

### 2. Test Contracts, Not Internals
- ✅ **DO:** Test the public interface and expected behavior
- ❌ **DON'T:** Test private methods, internal state, or implementation details
- **Example:** Test that `createLocation()` validates ownership shares total 100%, not how it stores data internally

### 3. Use Independent Validators
- ✅ **DO:** Use separate, independent validation logic in tests
- ❌ **DON'T:** Reuse the same logic being tested to validate results
- **Example:** For profit calculations, use manual calculations or known expected values, not the same calculation function

### 4. Tests Should Survive Refactoring
- ✅ **DO:** Write tests that focus on behavior and outcomes
- ❌ **DON'T:** Write tests that break when you improve code structure
- **Example:** Test that "location is created successfully" not "database.insert() is called with specific parameters"

**Why These Principles Matter:**
- Tests become documentation of expected behavior
- Refactoring doesn't break tests unnecessarily
- Tests catch real bugs, not implementation changes
- Tests remain maintainable as code evolves

## Testing Requirements

### Coverage Targets

- **Overall Target:** 80%+ code coverage
- **Business Logic:** 100% coverage required
- **Database Operations:** 90%+ coverage
- **UI Components:** 70%+ coverage (widget tests)

### Testing Levels

1. **Unit Tests** - Business logic, calculations, validations
2. **Integration Tests** - Database operations, sync operations
3. **Widget Tests** - UI components and interactions
4. **E2E Tests** - Complete user workflows (future)

## Unit Testing

### What to Test

- All business logic functions
- Calculation accuracy (profit, shares, etc.)
- Data validation rules
- Use cases
- Services (profit calculator, notification service)

### Test Structure

```dart
// test/application/services/profit_calculator_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/services/profit_calculator.dart';

void main() {
  group('ProfitCalculator', () {
    late ProfitCalculator calculator;
    
    setUp(() {
      calculator = ProfitCalculator();
    });
    
    test('should calculate daily profit correctly', () {
      // Arrange
      final sales = 5000.0;
      final expenses = 1200.0;
      
      // Act
      final profit = calculator.calculateDailyProfit(sales, expenses);
      
      // Assert
      expect(profit, 3800.0);
    });
    
    test('should calculate owner share profit correctly', () {
      // Arrange
      final locationProfit = 10000.0;
      final ownerShare = 60.0; // 60%
      
      // Act
      final ownerProfit = calculator.calculateOwnerShare(
        locationProfit, 
        ownerShare,
      );
      
      // Assert
      expect(ownerProfit, 6000.0);
    });
    
    test('should handle zero sales correctly', () {
      // Arrange
      final sales = 0.0;
      final expenses = 1000.0;
      
      // Act
      final profit = calculator.calculateDailyProfit(sales, expenses);
      
      // Assert
      expect(profit, -1000.0);
    });
  });
}
```

### Testing Principles in Practice

#### Example 1: Testing Correctness vs Implementation

**❌ BAD - Testing Implementation:**
```dart
test('should call subtract method', () {
  final calculator = ProfitCalculator();
  // This test breaks if we refactor to use a different method
  verify(calculator.subtract(5000, 1200)).called(1);
});
```

**✅ GOOD - Testing Correctness:**
```dart
test('should calculate daily profit correctly', () {
  final calculator = ProfitCalculator();
  final profit = calculator.calculateDailyProfit(5000, 1200);
  expect(profit, 3800.0); // Test the result, not how it's calculated
});
```

#### Example 2: Testing Contracts vs Internals

**❌ BAD - Testing Internals:**
```dart
test('should store location in database', () {
  final useCase = CreateLocationUseCase();
  final location = Location(name: 'Café Downtown');
  
  useCase.execute(location);
  
  // Testing internal database call - breaks if we change storage
  verify(database.insert('locations', location.toMap())).called(1);
});
```

**✅ GOOD - Testing Contract:**
```dart
test('should create location successfully', () async {
  final useCase = CreateLocationUseCase();
  final result = await useCase.execute(
    name: 'Café Downtown',
    shares: [OwnershipShare(owner: 'Owner A', percentage: 100)],
  );
  
  expect(result.isSuccess, true);
  expect(result.data?.name, 'Café Downtown');
  // Test can retrieve the created location
  final retrieved = await locationRepository.getById(result.data!.id);
  expect(retrieved, isNotNull);
});
```

#### Example 3: Using Independent Validators

**❌ BAD - Reusing Same Logic:**
```dart
test('should calculate profit correctly', () {
  final sales = 5000.0;
  final expenses = 1200.0;
  final profit = calculator.calculateProfit(sales, expenses);
  
  // Using the same calculation to validate - doesn't catch bugs!
  expect(profit, sales - expenses);
});
```

**✅ GOOD - Independent Validation:**
```dart
test('should calculate profit correctly', () {
  final sales = 5000.0;
  final expenses = 1200.0;
  final profit = calculator.calculateProfit(sales, expenses);
  
  // Use known expected value or manual calculation
  expect(profit, 3800.0); // Independent validation
});
```

#### Example 4: Tests That Survive Refactoring

**❌ BAD - Breaks on Refactoring:**
```dart
test('should create location with database insert', () {
  final useCase = CreateLocationUseCase(mockDatabase);
  useCase.execute(name: 'Café Downtown');
  
  // This breaks if we change from database.insert to repository.create
  verify(mockDatabase.insert(
    'locations',
    argThat(containsPair('name', 'Café Downtown')),
  )).called(1);
});
```

**✅ GOOD - Survives Refactoring:**
```dart
test('should create location with valid data', () async {
  final useCase = CreateLocationUseCase(repository);
  final result = await useCase.execute(
    name: 'Café Downtown',
    shares: [OwnershipShare(owner: 'Owner A', percentage: 100)],
  );
  
  // Tests behavior, not implementation
  expect(result.isSuccess, true);
  expect(result.data?.name, 'Café Downtown');
  
  // Verify by retrieving - works regardless of storage implementation
  final allLocations = await repository.getAll();
  expect(allLocations.any((l) => l.name == 'Café Downtown'), true);
});
```

### Calculation Testing

**Critical Calculations to Test:**

1. **Daily Profit:** `SUM(sales) - SUM(expenses)`
2. **Period Profit:** `SUM(daily_profit) for date range`
3. **Profit After Withdrawals:** `Period Profit - SUM(withdrawals)`
4. **Owner Share Profit:** `Location profit × (share % / 100)`
5. **Net Profit by Owner:** `SUM(owner_share_profit) across locations`

```dart
// test/application/services/profit_calculator_test.dart
test('should calculate profit after withdrawals', () {
  final periodProfit = 10000.0;
  final withdrawals = 2000.0;
  
  final profitAfterWithdrawals = calculator.calculateProfitAfterWithdrawals(
    periodProfit,
    withdrawals,
  );
  
  expect(profitAfterWithdrawals, 8000.0);
});

test('should calculate owner share from profit after withdrawals', () {
  final profitAfterWithdrawals = 8000.0;
  final ownerShare = 60.0;
  
  final ownerProfit = calculator.calculateOwnerShare(
    profitAfterWithdrawals,
    ownerShare,
  );
  
  expect(ownerProfit, 4800.0);
});
```

### Validation Testing

```dart
// test/application/use_cases/location_use_cases_test.dart
test('should reject location with invalid ownership shares', () {
  final shares = [
    OwnershipShare(owner: 'Owner A', percentage: 50),
    OwnershipShare(owner: 'Owner B', percentage: 40), // Total: 90%
  ];
  
  final result = useCase.validateOwnershipShares(shares);
  
  expect(result.isValid, false);
  expect(result.error, contains('must total 100%'));
});

test('should accept location with valid ownership shares', () {
  final shares = [
    OwnershipShare(owner: 'Owner A', percentage: 60),
    OwnershipShare(owner: 'Owner B', percentage: 40), // Total: 100%
  ];
  
  final result = useCase.validateOwnershipShares(shares);
  
  expect(result.isValid, true);
});
```

## Integration Testing

### Database Operations

```dart
// test/infrastructure/database/location_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/infrastructure/database/sqlite_location_repository.dart';

void main() {
  late Database database;
  late SqliteLocationRepository repository;
  
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  
  setUp(() async {
    database = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE locations (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            description TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            is_active BOOLEAN DEFAULT 1
          )
        ''');
      },
    );
    repository = SqliteLocationRepository(database);
  });
  
  tearDown(() async {
    await database.close();
  });
  
  test('should create and retrieve location', () async {
    // Arrange
    final location = Location(
      id: 'loc-1',
      name: 'Café Downtown',
      description: 'Main location',
      createdAt: DateTime.now(),
    );
    
    // Act
    await repository.createLocation(location);
    final retrieved = await repository.getLocationById('loc-1');
    
    // Assert
    expect(retrieved, isNotNull);
    expect(retrieved!.name, 'Café Downtown');
  });
  
  test('should update location', () async {
    // Arrange
    final location = Location(/* ... */);
    await repository.createLocation(location);
    
    final updated = location.copyWith(name: 'Updated Name');
    
    // Act
    await repository.updateLocation(updated);
    final retrieved = await repository.getLocationById(location.id);
    
    // Assert
    expect(retrieved!.name, 'Updated Name');
  });
  
  test('should delete location', () async {
    // Arrange
    final location = Location(/* ... */);
    await repository.createLocation(location);
    
    // Act
    await repository.deleteLocation(location.id);
    final retrieved = await repository.getLocationById(location.id);
    
    // Assert
    expect(retrieved, isNull);
  });
}
```

### Backup/Restore Testing

```dart
// test/infrastructure/storage/backup_service_test.dart
test('should create and restore JSON backup', () async {
  // Arrange
  final backupService = BackupService();
  final testData = createTestData();
  
  // Act - Create backup
  final backupFile = await backupService.createBackup(testData);
  
  // Act - Restore backup
  final restoredData = await backupService.restoreBackup(backupFile);
  
  // Assert
  expect(restoredData.locations.length, testData.locations.length);
  expect(restoredData.sales.length, testData.sales.length);
});
```

## Widget Testing

### Basic Widget Test

```dart
// test/presentation/widgets/location_card_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/presentation/widgets/location_card.dart';

void main() {
  testWidgets('should display location name and details', (tester) async {
    // Arrange
    final location = Location(
      id: 'loc-1',
      name: 'Café Downtown',
      description: 'Main location',
      createdAt: DateTime.now(),
    );
    
    // Act
    await tester.pumpWidget(
      MaterialApp(
        home: LocationCard(location: location),
      ),
    );
    
    // Assert
    expect(find.text('Café Downtown'), findsOneWidget);
    expect(find.text('Main location'), findsOneWidget);
  });
}
```

### Form Testing

```dart
// test/presentation/screens/add_location_screen_test.dart
testWidgets('should validate and submit location form', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: AddLocationScreen(),
    ),
  );
  
  // Enter location name
  await tester.enterText(find.byKey(Key('location_name_field')), 'Café Downtown');
  
  // Add ownership shares
  await tester.enterText(find.byKey(Key('owner_name_field')), 'Owner A');
  await tester.enterText(find.byKey(Key('share_percentage_field')), '100');
  
  // Submit form
  await tester.tap(find.byKey(Key('submit_button')));
  await tester.pumpAndSettle();
  
  // Verify success
  expect(find.text('Location created successfully'), findsOneWidget);
});
```

## Platform-Specific Testing

### Testing Platform Abstraction

```dart
// test/infrastructure/storage/platform_helper_test.dart
test('should get database path using path_provider', () async {
  // This test verifies platform abstraction works
  final path = await PlatformHelper.getDatabasePath();
  
  // Path should be valid regardless of platform
  expect(path, isNotEmpty);
  expect(path, contains('venuebook'));
});
```

## Test Organization

### Directory Structure

```
test/
├── application/
│   ├── use_cases/
│   └── services/
├── domain/
│   └── entities/
├── infrastructure/
│   ├── database/
│   └── storage/
└── presentation/
    ├── screens/
    └── widgets/
```

### Test File Naming

- Match source file structure
- Suffix with `_test.dart`
- Example: `location_use_cases_test.dart` for `location_use_cases.dart`

## Running Tests

### Run All Tests

```bash
flutter test
```

### Run Specific Test File

```bash
flutter test test/application/services/profit_calculator_test.dart
```

### Run with Coverage

```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

### Run Integration Tests

```bash
flutter test integration_test/
```

## Test Data

### Fixtures

```dart
// test/fixtures/location_fixtures.dart
class LocationFixtures {
  static Location createLocation({
    String? id,
    String? name,
  }) {
    return Location(
      id: id ?? 'loc-1',
      name: name ?? 'Café Downtown',
      description: 'Test location',
      createdAt: DateTime.now(),
    );
  }
  
  static List<OwnershipShare> createOwnershipShares() {
    return [
      OwnershipShare(owner: 'Owner A', percentage: 60),
      OwnershipShare(owner: 'Owner B', percentage: 40),
    ];
  }
}
```

## Best Practices

### Core Principles (MANDATORY)

1. **Test Correctness, Not Implementation**
   - Test that functions produce correct outputs for given inputs
   - Don't test internal method calls or implementation details
   - Tests should verify "what" not "how"

2. **Test Contracts, Not Internals**
   - Test public interfaces and expected behavior
   - Don't test private methods, internal state, or implementation details
   - Focus on the contract the code provides to its consumers

3. **Use Independent Validators**
   - Use separate, independent validation logic in tests
   - Don't reuse the same logic being tested to validate results
   - Use known expected values or manual calculations

4. **Tests Should Survive Refactoring**
   - Write tests that focus on behavior and outcomes
   - Don't write tests that break when you improve code structure
   - Tests should document expected behavior, not implementation

### Additional Best Practices

5. **Test Business Logic First**
   - Calculations, validations, use cases
   - These are the most critical and should have 100% coverage

6. **Use Descriptive Test Names**
   - `test('should calculate profit after withdrawals correctly')`
   - Test names should describe the expected behavior

7. **Arrange-Act-Assert Pattern**
   - Clear separation of test phases
   - Makes tests readable and maintainable

8. **Test Edge Cases**
   - Zero values, negative values, boundary conditions
   - Invalid inputs, error conditions

9. **Mock External Dependencies**
   - Database, file system, network
   - Use mocks to isolate the code under test

10. **Keep Tests Fast**
    - Use in-memory database for integration tests
    - Avoid real file system operations
    - Fast tests encourage running them frequently

11. **Test Platform Abstraction**
    - Verify platform-agnostic code works
    - Test that path_provider and responsive layouts function correctly

## Task Completion Requirements

### Mandatory Testing at Task End

**Every task MUST end with the following:**

1. **Write Unit Tests**
   - Write unit tests for all code completed in the task
   - Follow the core testing principles (correctness, contracts, independent validators, survive refactoring)
   - Target 80%+ coverage (100% for business logic)

2. **Run Full Test Suite**
   ```bash
   flutter test
   ```
   - Run the complete test suite, not just new tests
   - Verify all tests pass

3. **Fix All Issues Found**
   - **Find root causes, don't apply quick patches**
   - **Investigate thoroughly before implementing solutions**
   - Examples:
     - If a command isn't working, check if it's installed and ask if it can be installed rather than trying alternatives
     - If a test is failing, fix the underlying issue causing the bug rather than changing the test behavior
     - If code isn't working, understand why before implementing a workaround
   - **Don't mark task complete until all tests pass**

4. **Update Phase Plan**
   - Only mark task as `[x]` after tests pass
   - Add notes about any issues encountered and how they were resolved

## References

- [Technical Specification](../overview/tech_specs.md) - Section 10: Testing Requirements
- [Code Style Guide](../guides/development/code-style.md) - Testing patterns
- [Development Workflow](../guides/development/workflow.md) - Testing workflow

