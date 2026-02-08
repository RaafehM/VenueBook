import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/export/export_use_cases.dart';
import 'package:venuebook/infrastructure/export/export_service.dart';
import 'expense_providers.dart';
import 'location_providers.dart';
import 'sale_providers.dart';
import 'sales_category_providers.dart';

final exportServiceProvider = Provider<ExportService>((ref) {
  return ExportService();
});

final exportDataUseCaseProvider = Provider<ExportDataUseCase>((ref) {
  return ExportDataUseCase(
    ref.watch(exportServiceProvider),
    ref.watch(saleRepositoryProvider),
    ref.watch(expenseRepositoryProvider),
    ref.watch(locationRepositoryProvider),
    ref.watch(salesCategoryRepositoryProvider),
    ref.watch(expenseTypeRepositoryProvider),
  );
});

