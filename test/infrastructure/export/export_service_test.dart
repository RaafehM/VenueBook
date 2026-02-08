import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/infrastructure/export/export_service.dart';

void main() {
  group('ExportService', () {
    late ExportService service;
    late List<Sale> sales;
    late List<Expense> expenses;
    late Map<String, Location> locationMap;
    late Map<String, SalesCategory> categoryMap;
    late Map<String, ExpenseType> expenseTypeMap;

    setUp(() {
      service = ExportService();
      
      final now = DateTime(2024, 1, 1);
      final location = Location(
        id: 'loc1',
        name: 'Test Location',
        ownershipShares: [
          OwnershipShare(
            id: 'share1',
            locationId: 'loc1',
            ownerName: 'Owner 1',
            sharePercentage: 100.0,
            createdAt: now,
            updatedAt: now,
            accountOwnerId: 'owner-1',
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );
      locationMap = {'loc1': location};

      final category = SalesCategory(
        id: 'cat1',
        name: 'Test Category',
        createdAt: now,
        updatedAt: now,
      );
      categoryMap = {'cat1': category};

      final expenseType = ExpenseType(
        id: 'type1',
        name: 'Test Expense Type',
        createdAt: now,
        updatedAt: now,
      );
      expenseTypeMap = {'type1': expenseType};

      sales = [
        Sale(
          id: 'sale1',
          locationId: 'loc1',
          amount: 100.0,
          categoryId: 'cat1',
          notes: 'Test sale',
          transactionDate: DateTime(2024, 1, 15),
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
        ),
      ];

      expenses = [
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
    });

    test('exportSalesToCsv creates valid CSV file', () async {
      final fileName = 'test_sales.csv';
      final filePath = await service.exportSalesToCsv(
        sales: sales,
        locationMap: locationMap,
        categoryMap: categoryMap,
        fileName: fileName,
      );

      expect(filePath, isNotEmpty);
      final file = File(filePath);
      expect(await file.exists(), isTrue);

      final content = await file.readAsString();
      expect(content, contains('Date,Location,Category,Amount,Notes'));
      expect(content, contains('Test Location'));
      expect(content, contains('Test Category'));
      expect(content, contains('100.0'));
      expect(content, contains('Test sale'));

      await file.delete();
    });

    test('exportExpensesToCsv creates valid CSV file', () async {
      final fileName = 'test_expenses.csv';
      final filePath = await service.exportExpensesToCsv(
        expenses: expenses,
        locationMap: locationMap,
        expenseTypeMap: expenseTypeMap,
        fileName: fileName,
      );

      expect(filePath, isNotEmpty);
      final file = File(filePath);
      expect(await file.exists(), isTrue);

      final content = await file.readAsString();
      expect(content, contains('Date,Location,Expense Type,Description,Amount'));
      expect(content, contains('Test Location'));
      expect(content, contains('Test Expense Type'));
      expect(content, contains('50.0'));
      expect(content, contains('Test expense'));

      await file.delete();
    });

    test('exportCompleteReportToCsv creates valid CSV with summary', () async {
      final fileName = 'test_report.csv';
      final startDate = DateTime(2024, 1, 1);
      final endDate = DateTime(2024, 1, 31);
      
      final filePath = await service.exportCompleteReportToCsv(
        sales: sales,
        expenses: expenses,
        locationMap: locationMap,
        categoryMap: categoryMap,
        expenseTypeMap: expenseTypeMap,
        startDate: startDate,
        endDate: endDate,
        fileName: fileName,
      );

      expect(filePath, isNotEmpty);
      final file = File(filePath);
      expect(await file.exists(), isTrue);

      final content = await file.readAsString();
      expect(content, contains('VenueBooks Financial Report'));
      expect(content, contains('=== SALES ==='));
      expect(content, contains('=== EXPENSES ==='));
      expect(content, contains('=== SUMMARY ==='));
      expect(content, contains('Total Sales: 100.0'));
      expect(content, contains('Total Expenses: 50.0'));
      expect(content, contains('Net Profit: 50.0'));

      await file.delete();
    });

    test('exportSalesToExcel creates valid Excel file', () async {
      final fileName = 'test_sales.xlsx';
      final filePath = await service.exportSalesToExcel(
        sales: sales,
        locationMap: locationMap,
        categoryMap: categoryMap,
        fileName: fileName,
      );

      expect(filePath, isNotEmpty);
      final file = File(filePath);
      expect(await file.exists(), isTrue);

      final bytes = await file.readAsBytes();
      expect(bytes.isNotEmpty, isTrue);

      // Verify it's a valid Excel file by trying to decode it
      final excel = Excel.decodeBytes(bytes);
      expect(excel.tables.containsKey('Sales'), isTrue);
      final sheet = excel.tables['Sales']!;
      expect(sheet.maxRows, greaterThan(1)); // Header + data rows

      await file.delete();
    });

    test('exportExpensesToExcel creates valid Excel file', () async {
      final fileName = 'test_expenses.xlsx';
      final filePath = await service.exportExpensesToExcel(
        expenses: expenses,
        locationMap: locationMap,
        expenseTypeMap: expenseTypeMap,
        fileName: fileName,
      );

      expect(filePath, isNotEmpty);
      final file = File(filePath);
      expect(await file.exists(), isTrue);

      final bytes = await file.readAsBytes();
      expect(bytes.isNotEmpty, isTrue);

      // Verify it's a valid Excel file
      final excel = Excel.decodeBytes(bytes);
      expect(excel.tables.containsKey('Expenses'), isTrue);
      final sheet = excel.tables['Expenses']!;
      expect(sheet.maxRows, greaterThan(1));

      await file.delete();
    });

    test('exportCompleteReportToExcel creates valid Excel with multiple sheets', () async {
      final fileName = 'test_report.xlsx';
      final startDate = DateTime(2024, 1, 1);
      final endDate = DateTime(2024, 1, 31);
      
      final filePath = await service.exportCompleteReportToExcel(
        sales: sales,
        expenses: expenses,
        locationMap: locationMap,
        categoryMap: categoryMap,
        expenseTypeMap: expenseTypeMap,
        startDate: startDate,
        endDate: endDate,
        fileName: fileName,
      );

      expect(filePath, isNotEmpty);
      final file = File(filePath);
      expect(await file.exists(), isTrue);

      final bytes = await file.readAsBytes();
      expect(bytes.isNotEmpty, isTrue);

      // Verify it's a valid Excel file with multiple sheets
      final excel = Excel.decodeBytes(bytes);
      expect(excel.tables.containsKey('Summary'), isTrue);
      expect(excel.tables.containsKey('Sales'), isTrue);
      expect(excel.tables.containsKey('Expenses'), isTrue);

      await file.delete();
    });

    test('CSV export handles special characters in fields', () async {
      final saleWithSpecialChars = Sale(
        id: 'sale2',
        locationId: 'loc1',
        amount: 200.0,
        notes: 'Sale with "quotes" and, commas',
        transactionDate: DateTime(2024, 1, 16),
        createdAt: DateTime(2024, 1, 16),
        updatedAt: DateTime(2024, 1, 16),
      );

      final fileName = 'test_special.csv';
      final filePath = await service.exportSalesToCsv(
        sales: [saleWithSpecialChars],
        locationMap: locationMap,
        categoryMap: categoryMap,
        fileName: fileName,
      );

      final file = File(filePath);
      final content = await file.readAsString();
      // CSV should properly escape quotes
      expect(content, contains('"Sale with ""quotes"" and, commas"'));

      await file.delete();
    });
  });
}

