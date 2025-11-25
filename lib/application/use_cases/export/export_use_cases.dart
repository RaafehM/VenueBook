import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';
import 'package:venuebook/domain/repositories/sales_category_repository.dart';
import 'package:venuebook/infrastructure/export/export_service.dart';

enum ExportFormat { csv, excel }

enum ExportType { sales, expenses, complete }

class ExportDataUseCase {
  ExportDataUseCase(
    this._exportService,
    this._saleRepository,
    this._expenseRepository,
    this._locationRepository,
    this._salesCategoryRepository,
    this._expenseTypeRepository,
  );

  final ExportService _exportService;
  final SaleRepository _saleRepository;
  final ExpenseRepository _expenseRepository;
  final LocationRepository _locationRepository;
  final SalesCategoryRepository _salesCategoryRepository;
  final ExpenseTypeRepository _expenseTypeRepository;

  /// Exports data based on the specified type and format.
  ///
  /// Returns the file path of the exported file.
  Future<UseCaseResult<String>> execute({
    required ExportType exportType,
    required ExportFormat format,
    required DateTime startDate,
    required DateTime endDate,
    String? locationId,
  }) async {
    if (startDate.isAfter(endDate)) {
      return UseCaseResult.failure(
        'Start date must be before or equal to end date.',
      );
    }

    try {
      // Fetch locations, categories, and expense types for name resolution
      final locations = await _locationRepository.fetchLocations(
        includeInactive: true,
      );
      final locationMap = {
        for (final location in locations) location.id: location,
      };

      final categories = await _salesCategoryRepository.getAll(
        includeInactive: true,
      );
      final categoryMap = {
        for (final category in categories) category.id: category,
      };

      final expenseTypes = await _expenseTypeRepository.fetchTypes(
        includeInactive: true,
      );
      final expenseTypeMap = {
        for (final expenseType in expenseTypes) expenseType.id: expenseType,
      };

      // Generate file name
      final dateStr = _formatDateRange(startDate, endDate);
      final extension = format == ExportFormat.csv ? 'csv' : 'xlsx';
      final typeStr = exportType.name;
      final fileName = 'venuebooks_${typeStr}_$dateStr.$extension';

      // Fetch and export data based on type
      if (exportType == ExportType.sales) {
        final sales = await _saleRepository.fetchByDateRange(
          start: startDate.toUtc(),
          end: endDate.toUtc(),
          locationId: locationId,
        );

        if (format == ExportFormat.csv) {
          final filePath = await _exportService.exportSalesToCsv(
            sales: sales,
            locationMap: locationMap,
            categoryMap: categoryMap,
            fileName: fileName,
          );
          return UseCaseResult.success(filePath);
        } else {
          final filePath = await _exportService.exportSalesToExcel(
            sales: sales,
            locationMap: locationMap,
            categoryMap: categoryMap,
            fileName: fileName,
          );
          return UseCaseResult.success(filePath);
        }
      } else if (exportType == ExportType.expenses) {
        final expenses = await _expenseRepository.fetchByDateRange(
          start: startDate.toUtc(),
          end: endDate.toUtc(),
          locationId: locationId,
        );

        if (format == ExportFormat.csv) {
          final filePath = await _exportService.exportExpensesToCsv(
            expenses: expenses,
            locationMap: locationMap,
            expenseTypeMap: expenseTypeMap,
            fileName: fileName,
          );
          return UseCaseResult.success(filePath);
        } else {
          final filePath = await _exportService.exportExpensesToExcel(
            expenses: expenses,
            locationMap: locationMap,
            expenseTypeMap: expenseTypeMap,
            fileName: fileName,
          );
          return UseCaseResult.success(filePath);
        }
      } else {
        // Complete report
        final sales = await _saleRepository.fetchByDateRange(
          start: startDate.toUtc(),
          end: endDate.toUtc(),
          locationId: locationId,
        );
        final expenses = await _expenseRepository.fetchByDateRange(
          start: startDate.toUtc(),
          end: endDate.toUtc(),
          locationId: locationId,
        );

        if (format == ExportFormat.csv) {
          final filePath = await _exportService.exportCompleteReportToCsv(
            sales: sales,
            expenses: expenses,
            locationMap: locationMap,
            categoryMap: categoryMap,
            expenseTypeMap: expenseTypeMap,
            startDate: startDate,
            endDate: endDate,
            fileName: fileName,
          );
          return UseCaseResult.success(filePath);
        } else {
          final filePath = await _exportService.exportCompleteReportToExcel(
            sales: sales,
            expenses: expenses,
            locationMap: locationMap,
            categoryMap: categoryMap,
            expenseTypeMap: expenseTypeMap,
            startDate: startDate,
            endDate: endDate,
            fileName: fileName,
          );
          return UseCaseResult.success(filePath);
        }
      }
    } catch (error) {
      return UseCaseResult.failure(
        'Failed to export data: ${error.toString()}',
      );
    }
  }

  String _formatDateRange(DateTime start, DateTime end) {
    final startStr = '${start.year}${_pad(start.month)}${_pad(start.day)}';
    final endStr = '${end.year}${_pad(end.month)}${_pad(end.day)}';
    return '${startStr}_$endStr';
  }

  String _pad(int value) {
    return value.toString().padLeft(2, '0');
  }
}

