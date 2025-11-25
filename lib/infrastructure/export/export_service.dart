import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path/path.dart' as path;
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

/// Service for exporting financial data to CSV and Excel formats.
///
/// References:
/// - `docs/hub/development/phase-2-enhanced.md` (Data Export feature)
/// - `docs/hub/overview/tech_specs.md#593-data-export`
class ExportService {
  /// Exports sales data to CSV format.
  ///
  /// Returns the file path of the created CSV file.
  Future<String> exportSalesToCsv({
    required List<Sale> sales,
    required Map<String, Location> locationMap,
    required Map<String, SalesCategory> categoryMap,
    required String fileName,
  }) async {
    final csvLines = <String>[];
    
    // Header row
    csvLines.add(
      'Date,Location,Category,Amount,Notes,Created At,Updated At',
    );
    
    // Data rows
    for (final sale in sales) {
      final location = locationMap[sale.locationId]?.name ?? 'Unknown';
      final category = sale.categoryId != null
          ? (categoryMap[sale.categoryId]?.name ?? 'Unknown')
          : '';
      final date = _formatDate(sale.transactionDate);
      final createdAt = _formatDateTime(sale.createdAt);
      final updatedAt = _formatDateTime(sale.updatedAt);
      final notes = _escapeCsvField(sale.notes ?? '');
      
      csvLines.add(
        '$date,$location,$category,${sale.amount},$notes,$createdAt,$updatedAt',
      );
    }
    
    return await _writeFile(fileName, csvLines.join('\n'));
  }

  /// Exports expense data to CSV format.
  ///
  /// Returns the file path of the created CSV file.
  Future<String> exportExpensesToCsv({
    required List<Expense> expenses,
    required Map<String, Location> locationMap,
    required Map<String, ExpenseType> expenseTypeMap,
    required String fileName,
  }) async {
    final csvLines = <String>[];
    
    // Header row
    csvLines.add(
      'Date,Location,Expense Type,Description,Amount,Created At,Updated At',
    );
    
    // Data rows
    for (final expense in expenses) {
      final location = locationMap[expense.locationId]?.name ?? 'Unknown';
      final expenseType = expenseTypeMap[expense.expenseTypeId]?.name ?? 
          'Unknown';
      final date = _formatDate(expense.transactionDate);
      final createdAt = _formatDateTime(expense.createdAt);
      final updatedAt = _formatDateTime(expense.updatedAt);
      final description = _escapeCsvField(expense.description);
      
      csvLines.add(
        '$date,$location,$expenseType,$description,${expense.amount},$createdAt,$updatedAt',
      );
    }
    
    return await _writeFile(fileName, csvLines.join('\n'));
  }

  /// Exports complete financial report to CSV format.
  ///
  /// Returns the file path of the created CSV file.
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
    final csvLines = <String>[];
    
    // Report header
    csvLines.add('VenueBooks Financial Report');
    csvLines.add('Period: ${_formatDate(startDate)} to ${_formatDate(endDate)}');
    csvLines.add('Generated: ${_formatDateTime(DateTime.now())}');
    csvLines.add('');
    
    // Sales section
    csvLines.add('=== SALES ===');
    csvLines.add(
      'Date,Location,Category,Amount,Notes,Created At,Updated At',
    );
    for (final sale in sales) {
      final location = locationMap[sale.locationId]?.name ?? 'Unknown';
      final category = sale.categoryId != null
          ? (categoryMap[sale.categoryId]?.name ?? 'Unknown')
          : '';
      final date = _formatDate(sale.transactionDate);
      final createdAt = _formatDateTime(sale.createdAt);
      final updatedAt = _formatDateTime(sale.updatedAt);
      final notes = _escapeCsvField(sale.notes ?? '');
      
      csvLines.add(
        '$date,$location,$category,${sale.amount},$notes,$createdAt,$updatedAt',
      );
    }
    
    csvLines.add('');
    final totalSales = sales.fold<double>(
      0.0,
      (sum, sale) => sum + sale.amount,
    );
    csvLines.add('Total Sales: $totalSales');
    csvLines.add('');
    
    // Expenses section
    csvLines.add('=== EXPENSES ===');
    csvLines.add(
      'Date,Location,Expense Type,Description,Amount,Created At,Updated At',
    );
    for (final expense in expenses) {
      final location = locationMap[expense.locationId]?.name ?? 'Unknown';
      final expenseType = expenseTypeMap[expense.expenseTypeId]?.name ?? 
          'Unknown';
      final date = _formatDate(expense.transactionDate);
      final createdAt = _formatDateTime(expense.createdAt);
      final updatedAt = _formatDateTime(expense.updatedAt);
      final description = _escapeCsvField(expense.description);
      
      csvLines.add(
        '$date,$location,$expenseType,$description,${expense.amount},$createdAt,$updatedAt',
      );
    }
    
    csvLines.add('');
    final totalExpenses = expenses.fold<double>(
      0.0,
      (sum, expense) => sum + expense.amount,
    );
    csvLines.add('Total Expenses: $totalExpenses');
    csvLines.add('');
    
    // Summary
    csvLines.add('=== SUMMARY ===');
    csvLines.add('Total Sales: $totalSales');
    csvLines.add('Total Expenses: $totalExpenses');
    csvLines.add('Net Profit: ${totalSales - totalExpenses}');
    
    return await _writeFile(fileName, csvLines.join('\n'));
  }

  /// Exports sales data to Excel format (XLSX).
  ///
  /// Returns the file path of the created Excel file.
  Future<String> exportSalesToExcel({
    required List<Sale> sales,
    required Map<String, Location> locationMap,
    required Map<String, SalesCategory> categoryMap,
    required String fileName,
  }) async {
    final excel = Excel.createExcel();
    excel.delete('Sheet1');
    final sheet = excel['Sales'];
    
    // Header row
    sheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Location'),
      TextCellValue('Category'),
      TextCellValue('Amount'),
      TextCellValue('Notes'),
      TextCellValue('Created At'),
      TextCellValue('Updated At'),
    ]);
    
    // Style header row
    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('E0E0E0'),
    );
    for (var i = 0; i < 7; i++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          .cellStyle = headerStyle;
    }
    
    // Data rows
    for (var i = 0; i < sales.length; i++) {
      final sale = sales[i];
      final location = locationMap[sale.locationId]?.name ?? 'Unknown';
      final category = sale.categoryId != null
          ? (categoryMap[sale.categoryId]?.name ?? 'Unknown')
          : '';
      final date = _formatDate(sale.transactionDate);
      final createdAt = _formatDateTime(sale.createdAt);
      final updatedAt = _formatDateTime(sale.updatedAt);
      
      sheet.appendRow([
        TextCellValue(date),
        TextCellValue(location),
        TextCellValue(category),
        DoubleCellValue(sale.amount),
        TextCellValue(sale.notes ?? ''),
        TextCellValue(createdAt),
        TextCellValue(updatedAt),
      ]);
    }
    
    // Auto-size columns
    sheet.setColumnAutoFit(0);
    sheet.setColumnAutoFit(1);
    sheet.setColumnAutoFit(2);
    sheet.setColumnAutoFit(3);
    sheet.setColumnAutoFit(4);
    sheet.setColumnAutoFit(5);
    sheet.setColumnAutoFit(6);
    
    final fileBytes = excel.encode();
    if (fileBytes == null) {
      throw Exception('Failed to encode Excel file');
    }
    
    return await _writeFileBytes(fileName, fileBytes);
  }

  /// Exports expense data to Excel format (XLSX).
  ///
  /// Returns the file path of the created Excel file.
  Future<String> exportExpensesToExcel({
    required List<Expense> expenses,
    required Map<String, Location> locationMap,
    required Map<String, ExpenseType> expenseTypeMap,
    required String fileName,
  }) async {
    final excel = Excel.createExcel();
    excel.delete('Sheet1');
    final sheet = excel['Expenses'];
    
    // Header row
    sheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Location'),
      TextCellValue('Expense Type'),
      TextCellValue('Description'),
      TextCellValue('Amount'),
      TextCellValue('Created At'),
      TextCellValue('Updated At'),
    ]);
    
    // Style header row
    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('E0E0E0'),
    );
    for (var i = 0; i < 7; i++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          .cellStyle = headerStyle;
    }
    
    // Data rows
    for (var i = 0; i < expenses.length; i++) {
      final expense = expenses[i];
      final location = locationMap[expense.locationId]?.name ?? 'Unknown';
      final expenseType = expenseTypeMap[expense.expenseTypeId]?.name ?? 
          'Unknown';
      final date = _formatDate(expense.transactionDate);
      final createdAt = _formatDateTime(expense.createdAt);
      final updatedAt = _formatDateTime(expense.updatedAt);
      
      sheet.appendRow([
        TextCellValue(date),
        TextCellValue(location),
        TextCellValue(expenseType),
        TextCellValue(expense.description),
        DoubleCellValue(expense.amount),
        TextCellValue(createdAt),
        TextCellValue(updatedAt),
      ]);
    }
    
    // Auto-size columns
    sheet.setColumnAutoFit(0);
    sheet.setColumnAutoFit(1);
    sheet.setColumnAutoFit(2);
    sheet.setColumnAutoFit(3);
    sheet.setColumnAutoFit(4);
    sheet.setColumnAutoFit(5);
    sheet.setColumnAutoFit(6);
    
    final fileBytes = excel.encode();
    if (fileBytes == null) {
      throw Exception('Failed to encode Excel file');
    }
    
    return await _writeFileBytes(fileName, fileBytes);
  }

  /// Exports complete financial report to Excel format (XLSX).
  ///
  /// Returns the file path of the created Excel file.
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
    final excel = Excel.createExcel();
    excel.delete('Sheet1');
    
    // Summary sheet
    final summarySheet = excel['Summary'];
    summarySheet.appendRow([TextCellValue('VenueBooks Financial Report')]);
    summarySheet.appendRow([
      TextCellValue('Period: ${_formatDate(startDate)} to ${_formatDate(endDate)}'),
    ]);
    summarySheet.appendRow([TextCellValue('Generated: ${_formatDateTime(DateTime.now())}')]);
    summarySheet.appendRow([]);
    
    final totalSales = sales.fold<double>(
      0.0,
      (sum, sale) => sum + sale.amount,
    );
    final totalExpenses = expenses.fold<double>(
      0.0,
      (sum, expense) => sum + expense.amount,
    );
    final netProfit = totalSales - totalExpenses;
    
    summarySheet.appendRow([
      TextCellValue('Total Sales:'),
      DoubleCellValue(totalSales),
    ]);
    summarySheet.appendRow([
      TextCellValue('Total Expenses:'),
      DoubleCellValue(totalExpenses),
    ]);
    summarySheet.appendRow([
      TextCellValue('Net Profit:'),
      DoubleCellValue(netProfit),
    ]);
    
    // Sales sheet
    final salesSheet = excel['Sales'];
    salesSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Location'),
      TextCellValue('Category'),
      TextCellValue('Amount'),
      TextCellValue('Notes'),
      TextCellValue('Created At'),
      TextCellValue('Updated At'),
    ]);
    
    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('E0E0E0'),
    );
    for (var i = 0; i < 7; i++) {
      salesSheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      ).cellStyle = headerStyle;
    }
    
    for (final sale in sales) {
      final location = locationMap[sale.locationId]?.name ?? 'Unknown';
      final category = sale.categoryId != null
          ? (categoryMap[sale.categoryId]?.name ?? 'Unknown')
          : '';
      final date = _formatDate(sale.transactionDate);
      final createdAt = _formatDateTime(sale.createdAt);
      final updatedAt = _formatDateTime(sale.updatedAt);
      
      salesSheet.appendRow([
        TextCellValue(date),
        TextCellValue(location),
        TextCellValue(category),
        DoubleCellValue(sale.amount),
        TextCellValue(sale.notes ?? ''),
        TextCellValue(createdAt),
        TextCellValue(updatedAt),
      ]);
    }
    
    // Auto-size sales columns
    for (var i = 0; i < 7; i++) {
      salesSheet.setColumnAutoFit(i);
    }
    
    // Expenses sheet
    final expensesSheet = excel['Expenses'];
    expensesSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Location'),
      TextCellValue('Expense Type'),
      TextCellValue('Description'),
      TextCellValue('Amount'),
      TextCellValue('Created At'),
      TextCellValue('Updated At'),
    ]);
    
    for (var i = 0; i < 7; i++) {
      expensesSheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      ).cellStyle = headerStyle;
    }
    
    for (final expense in expenses) {
      final location = locationMap[expense.locationId]?.name ?? 'Unknown';
      final expenseType = expenseTypeMap[expense.expenseTypeId]?.name ?? 
          'Unknown';
      final date = _formatDate(expense.transactionDate);
      final createdAt = _formatDateTime(expense.createdAt);
      final updatedAt = _formatDateTime(expense.updatedAt);
      
      expensesSheet.appendRow([
        TextCellValue(date),
        TextCellValue(location),
        TextCellValue(expenseType),
        TextCellValue(expense.description),
        DoubleCellValue(expense.amount),
        TextCellValue(createdAt),
        TextCellValue(updatedAt),
      ]);
    }
    
    // Auto-size expenses columns
    for (var i = 0; i < 7; i++) {
      expensesSheet.setColumnAutoFit(i);
    }
    
    final fileBytes = excel.encode();
    if (fileBytes == null) {
      throw Exception('Failed to encode Excel file');
    }
    
    return await _writeFileBytes(fileName, fileBytes);
  }

  Future<String> _writeFile(String fileName, String content) async {
    final directory = Directory.systemTemp;
    final file = File(path.join(directory.path, fileName));
    await file.writeAsString(content);
    return file.path;
  }

  Future<String> _writeFileBytes(String fileName, List<int> bytes) async {
    final directory = Directory.systemTemp;
    final file = File(path.join(directory.path, fileName));
    await file.writeAsBytes(bytes);
    return file.path;
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    return '${localDate.year}-${_pad(localDate.month)}-${_pad(localDate.day)}';
  }

  String _formatDateTime(DateTime date) {
    final localDate = date.toLocal();
    return '${_formatDate(localDate)} ${_pad(localDate.hour)}:${_pad(localDate.minute)}:${_pad(localDate.second)}';
  }

  String _pad(int value) {
    return value.toString().padLeft(2, '0');
  }

  String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }
}

