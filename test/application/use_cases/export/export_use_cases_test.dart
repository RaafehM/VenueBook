import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/export/export_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';
import 'package:venuebook/domain/repositories/sales_category_repository.dart';
import 'package:venuebook/infrastructure/export/export_service.dart';

void main() {
  group('ExportDataUseCase', () {
    late ExportDataUseCase useCase;
    late MockExportService exportService;
    late MockSaleRepository saleRepository;
    late MockExpenseRepository expenseRepository;
    late MockLocationRepository locationRepository;
    late MockSalesCategoryRepository salesCategoryRepository;
    late MockExpenseTypeRepository expenseTypeRepository;

    setUp(() {
      exportService = MockExportService();
      saleRepository = MockSaleRepository();
      expenseRepository = MockExpenseRepository();
      locationRepository = MockLocationRepository();
      salesCategoryRepository = MockSalesCategoryRepository();
      expenseTypeRepository = MockExpenseTypeRepository();

      useCase = ExportDataUseCase(
        exportService,
        saleRepository,
        expenseRepository,
        locationRepository,
        salesCategoryRepository,
        expenseTypeRepository,
      );
    });

    test('execute validates date range', () async {
      final start = DateTime(2024, 1, 31);
      final end = DateTime(2024, 1, 1);

      final result = await useCase.execute(
        exportType: ExportType.sales,
        format: ExportFormat.csv,
        startDate: start,
        endDate: end,
      );

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Start date must be before'));
    });

    test('execute exports sales data successfully', () async {
      final start = DateTime(2024, 1, 1);
      final end = DateTime(2024, 1, 31);
      final sales = [
        Sale(
          id: 'sale1',
          locationId: 'loc1',
          amount: 100.0,
          transactionDate: DateTime(2024, 1, 15),
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
        ),
      ];

      saleRepository.sales = sales;
      locationRepository.locations = [
        Location(
          id: 'loc1',
          name: 'Location 1',
          ownershipShares: [
            OwnershipShare(
              id: 'share1',
              locationId: 'loc1',
              ownerName: 'Owner 1',
              sharePercentage: 100.0,
              createdAt: start,
              updatedAt: start,
              accountOwnerId: 'owner-1',
            ),
          ],
          createdAt: start,
          updatedAt: start,
        ),
      ];
      salesCategoryRepository.categories = [];
      expenseTypeRepository.expenseTypes = [];
      exportService.filePath = '/tmp/test.csv';

      final result = await useCase.execute(
        exportType: ExportType.sales,
        format: ExportFormat.csv,
        startDate: start,
        endDate: end,
      );

      expect(result.isSuccess, isTrue);
      expect(result.data, isNotEmpty);
      expect(exportService.exportSalesToCsvCalled, isTrue);
    });

    test('execute exports expenses data successfully', () async {
      final start = DateTime(2024, 1, 1);
      final end = DateTime(2024, 1, 31);
      final expenses = [
        Expense(
          id: 'exp1',
          locationId: 'loc1',
          expenseTypeId: 'type1',
          amount: 50.0,
          description: 'Test expense',
          transactionDate: DateTime(2024, 1, 15),
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
        ),
      ];

      expenseRepository.expenses = expenses;
      locationRepository.locations = [
        Location(
          id: 'loc1',
          name: 'Location 1',
          ownershipShares: [
            OwnershipShare(
              id: 'share1',
              locationId: 'loc1',
              ownerName: 'Owner 1',
              sharePercentage: 100.0,
              createdAt: start,
              updatedAt: start,
              accountOwnerId: 'owner-1',
            ),
          ],
          createdAt: start,
          updatedAt: start,
        ),
      ];
      salesCategoryRepository.categories = [];
      expenseTypeRepository.expenseTypes = [
        ExpenseType(
          id: 'type1',
          name: 'Type 1',
          createdAt: start,
          updatedAt: start,
        ),
      ];
      exportService.filePath = '/tmp/test.csv';

      final result = await useCase.execute(
        exportType: ExportType.expenses,
        format: ExportFormat.csv,
        startDate: start,
        endDate: end,
      );

      expect(result.isSuccess, isTrue);
      expect(result.data, isNotEmpty);
      expect(exportService.exportExpensesToCsvCalled, isTrue);
    });

    test('execute exports complete report successfully', () async {
      final start = DateTime(2024, 1, 1);
      final end = DateTime(2024, 1, 31);
      final sales = [
        Sale(
          id: 'sale1',
          locationId: 'loc1',
          amount: 100.0,
          transactionDate: DateTime(2024, 1, 15),
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
        ),
      ];
      final expenses = [
        Expense(
          id: 'exp1',
          locationId: 'loc1',
          expenseTypeId: 'type1',
          amount: 50.0,
          description: 'Test expense',
          transactionDate: DateTime(2024, 1, 15),
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
        ),
      ];

      saleRepository.sales = sales;
      expenseRepository.expenses = expenses;
      locationRepository.locations = [
        Location(
          id: 'loc1',
          name: 'Location 1',
          ownershipShares: [
            OwnershipShare(
              id: 'share1',
              locationId: 'loc1',
              ownerName: 'Owner 1',
              sharePercentage: 100.0,
              createdAt: start,
              updatedAt: start,
              accountOwnerId: 'owner-1',
            ),
          ],
          createdAt: start,
          updatedAt: start,
        ),
      ];
      salesCategoryRepository.categories = [];
      expenseTypeRepository.expenseTypes = [
        ExpenseType(
          id: 'type1',
          name: 'Type 1',
          createdAt: start,
          updatedAt: start,
        ),
      ];
      exportService.filePath = '/tmp/test.xlsx';

      final result = await useCase.execute(
        exportType: ExportType.complete,
        format: ExportFormat.excel,
        startDate: start,
        endDate: end,
      );

      expect(result.isSuccess, isTrue);
      expect(result.data, isNotEmpty);
      expect(exportService.exportCompleteReportToExcelCalled, isTrue);
    });
  });
}

// Mock implementations
class MockExportService extends ExportService {
  String filePath = '/tmp/test.csv';
  bool exportSalesToCsvCalled = false;
  bool exportExpensesToCsvCalled = false;
  bool exportCompleteReportToCsvCalled = false;
  bool exportSalesToExcelCalled = false;
  bool exportExpensesToExcelCalled = false;
  bool exportCompleteReportToExcelCalled = false;

  @override
  Future<String> exportSalesToCsv({
    required List<Sale> sales,
    required Map<String, Location> locationMap,
    required Map<String, SalesCategory> categoryMap,
    required String fileName,
  }) async {
    exportSalesToCsvCalled = true;
    return filePath;
  }

  @override
  Future<String> exportExpensesToCsv({
    required List<Expense> expenses,
    required Map<String, Location> locationMap,
    required Map<String, ExpenseType> expenseTypeMap,
    required String fileName,
  }) async {
    exportExpensesToCsvCalled = true;
    return filePath;
  }

  @override
  Future<String> exportCompleteReportToCsv({
    required List<Sale> sales,
    required List<Expense> expenses,
    required Map<String, Location> locationMap,
    required Map<String, SalesCategory> categoryMap,
    required Map<String, ExpenseType> expenseTypeMap,
    required DateTime startDate,
    required DateTime endDate,
    required String fileName,
  }) async {
    exportCompleteReportToCsvCalled = true;
    return filePath;
  }

  @override
  Future<String> exportSalesToExcel({
    required List<Sale> sales,
    required Map<String, Location> locationMap,
    required Map<String, SalesCategory> categoryMap,
    required String fileName,
  }) async {
    exportSalesToExcelCalled = true;
    return filePath.replaceAll('.csv', '.xlsx');
  }

  @override
  Future<String> exportExpensesToExcel({
    required List<Expense> expenses,
    required Map<String, Location> locationMap,
    required Map<String, ExpenseType> expenseTypeMap,
    required String fileName,
  }) async {
    exportExpensesToExcelCalled = true;
    return filePath.replaceAll('.csv', '.xlsx');
  }

  @override
  Future<String> exportCompleteReportToExcel({
    required List<Sale> sales,
    required List<Expense> expenses,
    required Map<String, Location> locationMap,
    required Map<String, SalesCategory> categoryMap,
    required Map<String, ExpenseType> expenseTypeMap,
    required DateTime startDate,
    required DateTime endDate,
    required String fileName,
  }) async {
    exportCompleteReportToExcelCalled = true;
    return filePath.replaceAll('.csv', '.xlsx');
  }
}

class MockSaleRepository implements SaleRepository {
  List<Sale> sales = [];

  @override
  Future<List<Sale>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? categoryId,
    int? limit,
    int? offset,
  }) async {
    return sales;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockExpenseRepository implements ExpenseRepository {
  List<Expense> expenses = [];

  @override
  Future<List<Expense>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
    int? limit,
    int? offset,
  }) async {
    return expenses;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockLocationRepository implements LocationRepository {
  List<Location> locations = [];

  @override
  Future<List<Location>> fetchLocations({bool includeInactive = false}) async {
    return locations;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockSalesCategoryRepository implements SalesCategoryRepository {
  List<SalesCategory> categories = [];

  @override
  Future<List<SalesCategory>> getAll({bool includeInactive = false}) async {
    return categories;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockExpenseTypeRepository implements ExpenseTypeRepository {
  List<ExpenseType> expenseTypes = [];

  @override
  Future<List<ExpenseType>> fetchTypes({bool includeInactive = false}) async {
    return expenseTypes;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
