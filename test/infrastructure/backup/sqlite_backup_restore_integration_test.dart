import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/entities/dashboard_metrics.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/infrastructure/backup/sqlite_backup_service.dart';
import 'package:venuebook/infrastructure/database/app_database.dart';
import 'package:venuebook/infrastructure/database/dashboard/sqlite_dashboard_report_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_account_owner_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_expense_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_expense_type_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_location_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_owner_withdrawal_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_sale_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_sales_category_repository.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this._path);

  final String _path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _path;
}

/// Baseline data structure to capture all data before backup
class _BaselineData {
  _BaselineData({
    required this.locations,
    required this.accountOwners,
    required this.sales,
    required this.expenses,
    required this.withdrawals,
    required this.salesCategories,
    required this.expenseTypes,
    required this.ownershipShares,
    required this.salesExpenseTrend,
    required this.locationProfits,
    required this.salesCategoryBreakdown,
    required this.expenseBreakdown,
    required this.totalSales,
    required this.totalExpenses,
    required this.totalWithdrawals,
    required this.appSettings,
    required this.missedDayNotifications,
  });

  final List<Location> locations;
  final List<AccountOwner> accountOwners;
  final List<Sale> sales;
  final List<Expense> expenses;
  final List<OwnerWithdrawal> withdrawals;
  final List<SalesCategory> salesCategories;
  final List<ExpenseType> expenseTypes;
  final Map<String, List<Location>> ownershipShares; // locationId -> shares
  final List<SalesExpenseTrendPoint> salesExpenseTrend;
  final List<LocationProfitChartEntry> locationProfits;
  final List<CategoryBreakdownSlice> salesCategoryBreakdown;
  final List<ExpenseBreakdownEntry> expenseBreakdown;
  final double totalSales;
  final double totalExpenses;
  final double totalWithdrawals;
  final Map<String, String> appSettings;
  final List<Map<String, dynamic>> missedDayNotifications;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late Database database;
  late SqliteBackupService backupService;
  late SqliteLocationRepository locationRepository;
  late SqliteAccountOwnerRepository accountOwnerRepository;
  late SqliteSaleRepository saleRepository;
  late SqliteExpenseRepository expenseRepository;
  late SqliteOwnerWithdrawalRepository withdrawalRepository;
  late SqliteSalesCategoryRepository salesCategoryRepository;
  late SqliteExpenseTypeRepository expenseTypeRepository;
  late SqliteDashboardReportRepository dashboardRepository;
  late GetTotalSalesForPeriodUseCase getTotalSalesUseCase;
  late GetTotalExpensesForPeriodUseCase getTotalExpensesUseCase;
  late GetTotalWithdrawalsForPeriodUseCase getTotalWithdrawalsUseCase;

  // Date range for testing (last 3 months)
  final now = DateTime.utc(2025, 1, 15, 12, 0);
  final startDate = DateTime.utc(2024, 10, 1);
  final endDate = DateTime.utc(2025, 1, 15);

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDir = Directory.systemTemp.createTempSync('venuebook_backup_test_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });

  tearDownAll(() {
    tempDir.deleteSync(recursive: true);
  });

  setUp(() async {
    await AppDatabase.instance.resetForTesting();
    database = await AppDatabase.instance.database;
    backupService = SqliteBackupService(
      database: database,
      documentsDirectoryProvider: () async => tempDir,
      nowProvider: () => now,
    );
    locationRepository = SqliteLocationRepository(database);
    accountOwnerRepository = SqliteAccountOwnerRepository(database);
    saleRepository = SqliteSaleRepository(database);
    expenseRepository = SqliteExpenseRepository(database);
    withdrawalRepository = SqliteOwnerWithdrawalRepository(database);
    salesCategoryRepository = SqliteSalesCategoryRepository(database);
    expenseTypeRepository = SqliteExpenseTypeRepository(database);
    dashboardRepository = SqliteDashboardReportRepository(database);
    getTotalSalesUseCase = GetTotalSalesForPeriodUseCase(saleRepository);
    getTotalExpensesUseCase = GetTotalExpensesForPeriodUseCase(expenseRepository);
    getTotalWithdrawalsUseCase =
        GetTotalWithdrawalsForPeriodUseCase(withdrawalRepository);
  });

  tearDown(() async {
    await AppDatabase.instance.resetForTesting();
  });

  group('SqliteBackupRestoreIntegration', () {
    test('full backup and restore cycle with comprehensive data', () async {
      // Step 1: Seed comprehensive data
      await _seedComprehensiveData(
        database,
        accountOwnerRepository,
        locationRepository,
        salesCategoryRepository,
        expenseTypeRepository,
        saleRepository,
        expenseRepository,
        withdrawalRepository,
        now,
      );

      // Step 2: Capture baseline data
      final baseline = await _captureBaselineData(
        locationRepository,
        accountOwnerRepository,
        saleRepository,
        expenseRepository,
        withdrawalRepository,
        salesCategoryRepository,
        expenseTypeRepository,
        dashboardRepository,
        getTotalSalesUseCase,
        getTotalExpensesUseCase,
        getTotalWithdrawalsUseCase,
        startDate,
        endDate,
        database,
      );

      // Step 3: Create backup
      final backupSummary = await backupService.createBackup();
      expect(backupSummary.filePath, isNotEmpty);
      expect(backupSummary.fileSize, greaterThan(0));
      expect(backupSummary.metadata['format'], 'venuebook-sqlite');
      expect(backupSummary.metadata['database_version'], AppDatabase.dbVersion);

      // Verify backup file exists
      final backupFile = File(backupSummary.filePath);
      expect(await backupFile.exists(), isTrue);
      expect(await backupFile.length(), greaterThan(0));

      // Step 4: Empty database
      await _emptyDatabase(database);
      await _verifyDatabaseEmpty(database);

      // Step 5: Restore from backup
      await backupService.restoreFromFile(backupSummary.filePath);

      // Get fresh database connection after restore
      final restoredDatabase = await AppDatabase.instance.database;
      
      // Verify database integrity
      final integrityResult = await restoredDatabase.rawQuery('PRAGMA integrity_check');
      final integrityCheck = integrityResult.first.values.first as String;
      expect(integrityCheck, 'ok');

      // Recreate repositories with fresh database connection
      final restoredLocationRepository = SqliteLocationRepository(restoredDatabase);
      final restoredAccountOwnerRepository = SqliteAccountOwnerRepository(restoredDatabase);
      final restoredSaleRepository = SqliteSaleRepository(restoredDatabase);
      final restoredExpenseRepository = SqliteExpenseRepository(restoredDatabase);
      final restoredWithdrawalRepository = SqliteOwnerWithdrawalRepository(restoredDatabase);
      final restoredSalesCategoryRepository = SqliteSalesCategoryRepository(restoredDatabase);
      final restoredExpenseTypeRepository = SqliteExpenseTypeRepository(restoredDatabase);
      final restoredDashboardRepository = SqliteDashboardReportRepository(restoredDatabase);
      final restoredGetTotalSalesUseCase = GetTotalSalesForPeriodUseCase(restoredSaleRepository);
      final restoredGetTotalExpensesUseCase = GetTotalExpensesForPeriodUseCase(restoredExpenseRepository);
      final restoredGetTotalWithdrawalsUseCase = GetTotalWithdrawalsForPeriodUseCase(restoredWithdrawalRepository);

      // Step 6: Validate restored data
      await _validateRestoredData(
        baseline,
        restoredLocationRepository,
        restoredAccountOwnerRepository,
        restoredSaleRepository,
        restoredExpenseRepository,
        restoredWithdrawalRepository,
        restoredSalesCategoryRepository,
        restoredExpenseTypeRepository,
        restoredDashboardRepository,
        restoredGetTotalSalesUseCase,
        restoredGetTotalExpensesUseCase,
        restoredGetTotalWithdrawalsUseCase,
        startDate,
        endDate,
        restoredDatabase,
      );
    });

    test('backup file is valid SQLite database', () async {
      await _seedComprehensiveData(
        database,
        accountOwnerRepository,
        locationRepository,
        salesCategoryRepository,
        expenseTypeRepository,
        saleRepository,
        expenseRepository,
        withdrawalRepository,
        now,
      );

      final backupSummary = await backupService.createBackup();
      final backupFile = File(backupSummary.filePath);

      // Verify SQLite header
      final bytes = await backupFile.readAsBytes();
      expect(bytes.length, greaterThanOrEqualTo(16));
      final header = String.fromCharCodes(bytes.take(16));
      expect(header, startsWith('SQLite format 3'));
    });

    test('database integrity check passes after restore', () async {
      await _seedComprehensiveData(
        database,
        accountOwnerRepository,
        locationRepository,
        salesCategoryRepository,
        expenseTypeRepository,
        saleRepository,
        expenseRepository,
        withdrawalRepository,
        now,
      );

      final backupSummary = await backupService.createBackup();
      await _emptyDatabase(database);
      await backupService.restoreFromFile(backupSummary.filePath);

      final db = await AppDatabase.instance.database;
      final integrityResult = await db.rawQuery('PRAGMA integrity_check');
      final integrityCheck = integrityResult.first.values.first as String;
      expect(integrityCheck, 'ok');
    });
  });
}

/// Seeds comprehensive data across all entity types
Future<void> _seedComprehensiveData(
  Database db,
  SqliteAccountOwnerRepository accountOwnerRepo,
  SqliteLocationRepository locationRepo,
  SqliteSalesCategoryRepository salesCategoryRepo,
  SqliteExpenseTypeRepository expenseTypeRepo,
  SqliteSaleRepository saleRepo,
  SqliteExpenseRepository expenseRepo,
  SqliteOwnerWithdrawalRepository withdrawalRepo,
  DateTime baseTime,
) async {
  // Create account owners
  final owner1 = AccountOwner(
    id: 'owner-1',
    name: 'John Smith',
    createdAt: baseTime.subtract(const Duration(days: 100)),
    updatedAt: baseTime.subtract(const Duration(days: 100)),
  );
  final owner2 = AccountOwner(
    id: 'owner-2',
    name: 'Jane Doe',
    createdAt: baseTime.subtract(const Duration(days: 100)),
    updatedAt: baseTime.subtract(const Duration(days: 100)),
  );
  final owner3 = AccountOwner(
    id: 'owner-3',
    name: 'Bob Johnson',
    createdAt: baseTime.subtract(const Duration(days: 100)),
    updatedAt: baseTime.subtract(const Duration(days: 100)),
  );

  await accountOwnerRepo.create(owner1);
  await accountOwnerRepo.create(owner2);
  await accountOwnerRepo.create(owner3);

  // Create locations with ownership shares
  final location1 = Location(
    id: 'loc-1',
    name: 'Main Hall',
    description: 'Primary venue location',
    createdAt: baseTime.subtract(const Duration(days: 90)),
    updatedAt: baseTime.subtract(const Duration(days: 90)),
    ownershipShares: [
      OwnershipShare(
        id: 'share-1-1',
        locationId: 'loc-1',
        ownerName: 'John Smith',
        accountOwnerId: 'owner-1',
        sharePercentage: 60.0,
        createdAt: baseTime.subtract(const Duration(days: 90)),
        updatedAt: baseTime.subtract(const Duration(days: 90)),
      ),
      OwnershipShare(
        id: 'share-1-2',
        locationId: 'loc-1',
        ownerName: 'Jane Doe',
        accountOwnerId: 'owner-2',
        sharePercentage: 40.0,
        createdAt: baseTime.subtract(const Duration(days: 90)),
        updatedAt: baseTime.subtract(const Duration(days: 90)),
      ),
    ],
  );

  final location2 = Location(
    id: 'loc-2',
    name: 'Annex Building',
    description: 'Secondary location',
    createdAt: baseTime.subtract(const Duration(days: 80)),
    updatedAt: baseTime.subtract(const Duration(days: 80)),
    ownershipShares: [
      OwnershipShare(
        id: 'share-2-1',
        locationId: 'loc-2',
        ownerName: 'Bob Johnson',
        accountOwnerId: 'owner-3',
        sharePercentage: 100.0,
        createdAt: baseTime.subtract(const Duration(days: 80)),
        updatedAt: baseTime.subtract(const Duration(days: 80)),
      ),
    ],
  );

  final location3 = Location(
    id: 'loc-3',
    name: 'Event Center',
    description: 'Large event space',
    createdAt: baseTime.subtract(const Duration(days: 70)),
    updatedAt: baseTime.subtract(const Duration(days: 70)),
    ownershipShares: [
      OwnershipShare(
        id: 'share-3-1',
        locationId: 'loc-3',
        ownerName: 'John Smith',
        accountOwnerId: 'owner-1',
        sharePercentage: 50.0,
        createdAt: baseTime.subtract(const Duration(days: 70)),
        updatedAt: baseTime.subtract(const Duration(days: 70)),
      ),
      OwnershipShare(
        id: 'share-3-2',
        locationId: 'loc-3',
        ownerName: 'Jane Doe',
        accountOwnerId: 'owner-2',
        sharePercentage: 50.0,
        createdAt: baseTime.subtract(const Duration(days: 70)),
        updatedAt: baseTime.subtract(const Duration(days: 70)),
      ),
    ],
  );

  await locationRepo.create(location1);
  await locationRepo.create(location2);
  await locationRepo.create(location3);

  // Create sales categories
  final category1 = SalesCategory(
    id: 'cat-food',
    name: 'Food',
    description: 'Food sales',
    createdAt: baseTime.subtract(const Duration(days: 90)),
    updatedAt: baseTime.subtract(const Duration(days: 90)),
  );
  final category2 = SalesCategory(
    id: 'cat-beverages',
    name: 'Beverages',
    description: 'Beverage sales',
    createdAt: baseTime.subtract(const Duration(days: 90)),
    updatedAt: baseTime.subtract(const Duration(days: 90)),
  );
  final category3 = SalesCategory(
    id: 'cat-merchandise',
    name: 'Merchandise',
    description: 'Merchandise sales',
    createdAt: baseTime.subtract(const Duration(days: 90)),
    updatedAt: baseTime.subtract(const Duration(days: 90)),
  );
  final category4 = SalesCategory(
    id: 'cat-services',
    name: 'Services',
    description: 'Service sales',
    createdAt: baseTime.subtract(const Duration(days: 90)),
    updatedAt: baseTime.subtract(const Duration(days: 90)),
  );

  await salesCategoryRepo.create(category1);
  await salesCategoryRepo.create(category2);
  await salesCategoryRepo.create(category3);
  await salesCategoryRepo.create(category4);

  // Create custom expense types (defaults are already seeded: salary, utility, rent, supplies, maintenance, marketing, other)
  final customExpenseType1 = ExpenseType(
    id: 'exp-custom-1',
    name: 'Insurance',
    createdAt: baseTime.subtract(const Duration(days: 90)),
    updatedAt: baseTime.subtract(const Duration(days: 90)),
  );
  final customExpenseType2 = ExpenseType(
    id: 'exp-custom-2',
    name: 'Legal Fees',
    createdAt: baseTime.subtract(const Duration(days: 90)),
    updatedAt: baseTime.subtract(const Duration(days: 90)),
  );

  await expenseTypeRepo.create(customExpenseType1);
  await expenseTypeRepo.create(customExpenseType2);

  // Create sales entries (10-15 entries across different dates and locations)
  final sales = <Sale>[];
  var saleIdCounter = 1;
  for (var i = 0; i < 15; i++) {
    final date = baseTime.subtract(Duration(days: i * 3));
    final locationId = i % 3 == 0
        ? 'loc-1'
        : i % 3 == 1
            ? 'loc-2'
            : 'loc-3';
    final categoryId = i % 4 == 0
        ? 'cat-food'
        : i % 4 == 1
            ? 'cat-beverages'
            : i % 4 == 2
                ? 'cat-merchandise'
                : 'cat-services';
    final amount = 1000.0 + (i * 100.0);

    final sale = Sale(
      id: 'sale-$saleIdCounter',
      locationId: locationId,
      amount: amount,
      categoryId: categoryId,
      notes: 'Test sale $saleIdCounter',
      transactionDate: date,
      createdAt: date,
      updatedAt: date,
    );
    sales.add(sale);
    await saleRepo.create(sale);
    saleIdCounter++;
  }

  // Create expense entries (10-15 entries)
  final expenses = <Expense>[];
  var expenseIdCounter = 1;
  for (var i = 0; i < 12; i++) {
    final date = baseTime.subtract(Duration(days: i * 4));
    final locationId = i % 3 == 0
        ? 'loc-1'
        : i % 3 == 1
            ? 'loc-2'
            : 'loc-3';
    final expenseTypeId = i % 2 == 0 ? 'rent' : 'utility';
    final amount = 500.0 + (i * 50.0);

    final expense = Expense(
      id: 'expense-$expenseIdCounter',
      locationId: locationId,
      expenseTypeId: expenseTypeId,
      amount: amount,
      description: 'Test expense $expenseIdCounter',
      transactionDate: date,
      createdAt: date,
      updatedAt: date,
    );
    expenses.add(expense);
    await expenseRepo.create(expense);
    expenseIdCounter++;
  }

  // Create owner withdrawals (3-5 entries)
  final withdrawal1 = OwnerWithdrawal(
    id: 'withdrawal-1',
    accountOwnerId: 'owner-1',
    amount: 2000.0,
    purpose: 'Monthly distribution',
    withdrawalDate: baseTime.subtract(const Duration(days: 30)),
    deductByShares: false,
    createdAt: baseTime.subtract(const Duration(days: 30)),
    updatedAt: baseTime.subtract(const Duration(days: 30)),
  );
  final withdrawal2 = OwnerWithdrawal(
    id: 'withdrawal-2',
    accountOwnerId: 'owner-2',
    amount: 1500.0,
    purpose: 'Quarterly bonus',
    withdrawalDate: baseTime.subtract(const Duration(days: 20)),
    deductByShares: false,
    createdAt: baseTime.subtract(const Duration(days: 20)),
    updatedAt: baseTime.subtract(const Duration(days: 20)),
  );
  final withdrawal3 = OwnerWithdrawal(
    id: 'withdrawal-3',
    accountOwnerId: 'owner-3',
    amount: 3000.0,
    purpose: 'Equipment purchase',
    withdrawalDate: baseTime.subtract(const Duration(days: 10)),
    deductByShares: false,
    createdAt: baseTime.subtract(const Duration(days: 10)),
    updatedAt: baseTime.subtract(const Duration(days: 10)),
  );

  await withdrawalRepo.create(withdrawal1);
  await withdrawalRepo.create(withdrawal2);
  await withdrawalRepo.create(withdrawal3);

  // Create missed day notifications
  final nowStr = baseTime.toUtc().toIso8601String();
  await db.insert('missed_day_notifications', {
    'id': 'missed-1',
    'missed_date': baseTime.subtract(const Duration(days: 5)).toUtc().toIso8601String(),
    'missing_sales': 1,
    'missing_expenses': 0,
    'is_dismissed': 0,
    'dismissed_at': null,
    'created_at': nowStr,
  });
  await db.insert('missed_day_notifications', {
    'id': 'missed-2',
    'missed_date': baseTime.subtract(const Duration(days: 8)).toUtc().toIso8601String(),
    'missing_sales': 0,
    'missing_expenses': 1,
    'is_dismissed': 0,
    'dismissed_at': null,
    'created_at': nowStr,
  });
  await db.insert('missed_day_notifications', {
    'id': 'missed-3',
    'missed_date': baseTime.subtract(const Duration(days: 12)).toUtc().toIso8601String(),
    'missing_sales': 1,
    'missing_expenses': 1,
    'is_dismissed': 1,
    'dismissed_at': nowStr,
    'created_at': nowStr,
  });

  // Create app settings
  await db.insert('app_settings', {
    'key': 'theme',
    'value': 'dark',
    'updated_at': nowStr,
  });
  await db.insert('app_settings', {
    'key': 'notification_days',
    'value': '5',
    'updated_at': nowStr,
  });
  await db.insert('app_settings', {
    'key': 'currency',
    'value': 'USD',
    'updated_at': nowStr,
  });
}

/// Captures baseline data for comparison after restore
Future<_BaselineData> _captureBaselineData(
  SqliteLocationRepository locationRepo,
  SqliteAccountOwnerRepository accountOwnerRepo,
  SqliteSaleRepository saleRepo,
  SqliteExpenseRepository expenseRepo,
  SqliteOwnerWithdrawalRepository withdrawalRepo,
  SqliteSalesCategoryRepository salesCategoryRepo,
  SqliteExpenseTypeRepository expenseTypeRepo,
  SqliteDashboardReportRepository dashboardRepo,
  GetTotalSalesForPeriodUseCase getTotalSalesUseCase,
  GetTotalExpensesForPeriodUseCase getTotalExpensesUseCase,
  GetTotalWithdrawalsForPeriodUseCase getTotalWithdrawalsUseCase,
  DateTime startDate,
  DateTime endDate,
  Database db,
) async {
  final locations = await locationRepo.fetchLocations(includeInactive: true);
  final accountOwners = await accountOwnerRepo.fetchOwners(includeInactive: true);
  final sales = await saleRepo.fetchByDateRange(start: startDate, end: endDate);
  final expenses = await expenseRepo.fetchByDateRange(start: startDate, end: endDate);
  final withdrawals = await withdrawalRepo.fetchByDateRange(start: startDate, end: endDate);
  final salesCategories = await salesCategoryRepo.getAll(includeInactive: true);
  final expenseTypes = await expenseTypeRepo.fetchTypes(includeInactive: true);

  // Get ownership shares per location
  final ownershipSharesMap = <String, List<Location>>{};
  for (final location in locations) {
    ownershipSharesMap[location.id] = [location];
  }

  // Dashboard queries
  final salesExpenseTrend = await dashboardRepo.fetchSalesExpenseTrend(
    start: startDate,
    end: endDate,
  );
  final locationProfits = await dashboardRepo.fetchLocationProfits(
    start: startDate,
    end: endDate,
  );
  final salesCategoryBreakdown = await dashboardRepo.fetchSalesCategoryBreakdown(
    start: startDate,
    end: endDate,
  );

  // Get expense breakdown (using use case)
  final expenseBreakdown = <ExpenseBreakdownEntry>[];
  final expenseBreakdownResult = await GetExpenseBreakdownUseCase(
    expenseRepo,
    expenseTypeRepo,
  ).execute(start: startDate, end: endDate);
  if (expenseBreakdownResult.isSuccess) {
    expenseBreakdown.addAll(expenseBreakdownResult.data!);
  }

  // Get totals
  final totalSalesResult = await getTotalSalesUseCase.execute(
    start: startDate,
    end: endDate,
  );
  final totalSales = totalSalesResult.isSuccess ? totalSalesResult.data! : 0.0;

  final totalExpensesResult = await getTotalExpensesUseCase.execute(
    start: startDate,
    end: endDate,
  );
  final totalExpenses = totalExpensesResult.isSuccess ? totalExpensesResult.data! : 0.0;

  final totalWithdrawalsResult = await getTotalWithdrawalsUseCase.execute(
    start: startDate,
    end: endDate,
  );
  final totalWithdrawals =
      totalWithdrawalsResult.isSuccess ? totalWithdrawalsResult.data! : 0.0;

  // Get app settings
  final settingsRows = await db.query('app_settings');
  final appSettings = <String, String>{};
  for (final row in settingsRows) {
    appSettings[row['key'] as String] = row['value'] as String;
  }

  // Get missed day notifications
  final missedDayRows = await db.query('missed_day_notifications');
  final missedDayNotifications = missedDayRows.map((row) => row as Map<String, dynamic>).toList();

  return _BaselineData(
    locations: locations,
    accountOwners: accountOwners,
    sales: sales,
    expenses: expenses,
    withdrawals: withdrawals,
    salesCategories: salesCategories,
    expenseTypes: expenseTypes,
    ownershipShares: ownershipSharesMap,
    salesExpenseTrend: salesExpenseTrend,
    locationProfits: locationProfits,
    salesCategoryBreakdown: salesCategoryBreakdown,
    expenseBreakdown: expenseBreakdown,
    totalSales: totalSales,
    totalExpenses: totalExpenses,
    totalWithdrawals: totalWithdrawals,
    appSettings: appSettings,
    missedDayNotifications: missedDayNotifications,
  );
}

/// Empties all data from the database in proper order
Future<void> _emptyDatabase(Database db) async {
  // Delete in order respecting foreign keys
  await db.delete('attachments');
  await db.delete('missed_day_notifications');
  await db.delete('owner_withdrawals');
  await db.delete('expenses');
  await db.delete('sales');
  await db.delete('ownership_shares');
  await db.delete('sales_categories');
  await db.delete('expense_types');
  await db.delete('locations');
  await db.delete('account_owners');
  await db.delete('app_settings');
  await db.delete('backups');
}

/// Verifies that the database is empty
Future<void> _verifyDatabaseEmpty(Database db) async {
  expect(await db.query('locations'), isEmpty);
  expect(await db.query('account_owners'), isEmpty);
  expect(await db.query('sales'), isEmpty);
  expect(await db.query('expenses'), isEmpty);
  expect(await db.query('owner_withdrawals'), isEmpty);
  expect(await db.query('sales_categories'), isEmpty);
  expect(await db.query('expense_types'), isEmpty);
  expect(await db.query('ownership_shares'), isEmpty);
  expect(await db.query('app_settings'), isEmpty);
  expect(await db.query('missed_day_notifications'), isEmpty);
}

/// Validates that restored data matches baseline data
Future<void> _validateRestoredData(
  _BaselineData baseline,
  SqliteLocationRepository locationRepo,
  SqliteAccountOwnerRepository accountOwnerRepo,
  SqliteSaleRepository saleRepo,
  SqliteExpenseRepository expenseRepo,
  SqliteOwnerWithdrawalRepository withdrawalRepo,
  SqliteSalesCategoryRepository salesCategoryRepo,
  SqliteExpenseTypeRepository expenseTypeRepo,
  SqliteDashboardReportRepository dashboardRepo,
  GetTotalSalesForPeriodUseCase getTotalSalesUseCase,
  GetTotalExpensesForPeriodUseCase getTotalExpensesUseCase,
  GetTotalWithdrawalsForPeriodUseCase getTotalWithdrawalsUseCase,
  DateTime startDate,
  DateTime endDate,
  Database db,
) async {
  // Verify entity counts
  final restoredLocations = await locationRepo.fetchLocations(includeInactive: true);
  final restoredAccountOwners = await accountOwnerRepo.fetchOwners(includeInactive: true);
  final restoredSales = await saleRepo.fetchByDateRange(start: startDate, end: endDate);
  final restoredExpenses = await expenseRepo.fetchByDateRange(start: startDate, end: endDate);
  final restoredWithdrawals = await withdrawalRepo.fetchByDateRange(start: startDate, end: endDate);
  final restoredSalesCategories = await salesCategoryRepo.getAll(includeInactive: true);
  final restoredExpenseTypes = await expenseTypeRepo.fetchTypes(includeInactive: true);

  expect(restoredLocations.length, baseline.locations.length);
  expect(restoredAccountOwners.length, baseline.accountOwners.length);
  expect(restoredSales.length, baseline.sales.length);
  expect(restoredExpenses.length, baseline.expenses.length);
  expect(restoredWithdrawals.length, baseline.withdrawals.length);
  expect(restoredSalesCategories.length, baseline.salesCategories.length);
  expect(restoredExpenseTypes.length, baseline.expenseTypes.length);

  // Verify locations match
  final locationMap = {for (var l in restoredLocations) l.id: l};
  for (final baselineLocation in baseline.locations) {
    final restored = locationMap[baselineLocation.id];
    expect(restored, isNotNull);
    expect(restored!.name, baselineLocation.name);
    expect(restored.description, baselineLocation.description);
    expect(restored.ownershipShares.length, baselineLocation.ownershipShares.length);
  }

  // Verify account owners match
  final ownerMap = {for (var o in restoredAccountOwners) o.id: o};
  for (final baselineOwner in baseline.accountOwners) {
    final restored = ownerMap[baselineOwner.id];
    expect(restored, isNotNull);
    expect(restored!.name, baselineOwner.name);
  }

  // Verify sales match
  final salesMap = {for (var s in restoredSales) s.id: s};
  for (final baselineSale in baseline.sales) {
    final restored = salesMap[baselineSale.id];
    expect(restored, isNotNull);
    expect(restored!.amount, baselineSale.amount);
    expect(restored.locationId, baselineSale.locationId);
    expect(restored.categoryId, baselineSale.categoryId);
  }

  // Verify expenses match
  final expensesMap = {for (var e in restoredExpenses) e.id: e};
  for (final baselineExpense in baseline.expenses) {
    final restored = expensesMap[baselineExpense.id];
    expect(restored, isNotNull);
    expect(restored!.amount, baselineExpense.amount);
    expect(restored.locationId, baselineExpense.locationId);
    expect(restored.expenseTypeId, baselineExpense.expenseTypeId);
  }

  // Verify withdrawals match
  final withdrawalsMap = {for (var w in restoredWithdrawals) w.id: w};
  for (final baselineWithdrawal in baseline.withdrawals) {
    final restored = withdrawalsMap[baselineWithdrawal.id];
    expect(restored, isNotNull);
    expect(restored!.amount, baselineWithdrawal.amount);
    expect(restored.accountOwnerId, baselineWithdrawal.accountOwnerId);
  }

  // Verify dashboard queries return same results
  final restoredSalesExpenseTrend = await dashboardRepo.fetchSalesExpenseTrend(
    start: startDate,
    end: endDate,
  );
  expect(restoredSalesExpenseTrend.length, baseline.salesExpenseTrend.length);
  for (var i = 0; i < restoredSalesExpenseTrend.length; i++) {
    expect(restoredSalesExpenseTrend[i].date, baseline.salesExpenseTrend[i].date);
    expect(restoredSalesExpenseTrend[i].totalSales, baseline.salesExpenseTrend[i].totalSales);
    expect(restoredSalesExpenseTrend[i].totalExpenses, baseline.salesExpenseTrend[i].totalExpenses);
  }

  final restoredLocationProfits = await dashboardRepo.fetchLocationProfits(
    start: startDate,
    end: endDate,
  );
  expect(restoredLocationProfits.length, baseline.locationProfits.length);
  for (var i = 0; i < restoredLocationProfits.length; i++) {
    expect(restoredLocationProfits[i].locationId, baseline.locationProfits[i].locationId);
    expect(restoredLocationProfits[i].totalSales, baseline.locationProfits[i].totalSales);
    expect(restoredLocationProfits[i].totalExpenses, baseline.locationProfits[i].totalExpenses);
  }

  final restoredSalesCategoryBreakdown = await dashboardRepo.fetchSalesCategoryBreakdown(
    start: startDate,
    end: endDate,
  );
  expect(restoredSalesCategoryBreakdown.length, baseline.salesCategoryBreakdown.length);

  // Verify totals match
  final restoredTotalSalesResult = await getTotalSalesUseCase.execute(
    start: startDate,
    end: endDate,
  );
  expect(restoredTotalSalesResult.isSuccess, isTrue);
  expect(restoredTotalSalesResult.data, closeTo(baseline.totalSales, 0.01));

  final restoredTotalExpensesResult = await getTotalExpensesUseCase.execute(
    start: startDate,
    end: endDate,
  );
  expect(restoredTotalExpensesResult.isSuccess, isTrue);
  expect(restoredTotalExpensesResult.data, closeTo(baseline.totalExpenses, 0.01));

  final restoredTotalWithdrawalsResult = await getTotalWithdrawalsUseCase.execute(
    start: startDate,
    end: endDate,
  );
  expect(restoredTotalWithdrawalsResult.isSuccess, isTrue);
  expect(restoredTotalWithdrawalsResult.data, closeTo(baseline.totalWithdrawals, 0.01));

  // Verify app settings
  final restoredSettingsRows = await db.query('app_settings');
  final restoredSettings = <String, String>{};
  for (final row in restoredSettingsRows) {
    restoredSettings[row['key'] as String] = row['value'] as String;
  }
  expect(restoredSettings.length, baseline.appSettings.length);
  for (final key in baseline.appSettings.keys) {
    expect(restoredSettings[key], baseline.appSettings[key]);
  }

  // Verify missed day notifications
  final restoredMissedDayRows = await db.query('missed_day_notifications');
  expect(restoredMissedDayRows.length, baseline.missedDayNotifications.length);
}

