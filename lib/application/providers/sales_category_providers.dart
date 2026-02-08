import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/domain/repositories/sales_category_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_sales_category_repository.dart';

import 'location_providers.dart';

final salesCategoryRepositoryProvider =
    Provider<SalesCategoryRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteSalesCategoryRepository(database);
});

final createSalesCategoryUseCaseProvider =
    Provider<CreateSalesCategoryUseCase>((ref) {
  return CreateSalesCategoryUseCase(
    ref.watch(salesCategoryRepositoryProvider),
  );
});

final updateSalesCategoryUseCaseProvider =
    Provider<UpdateSalesCategoryUseCase>((ref) {
  return UpdateSalesCategoryUseCase(
    ref.watch(salesCategoryRepositoryProvider),
  );
});

final archiveSalesCategoryUseCaseProvider =
    Provider<ArchiveSalesCategoryUseCase>((ref) {
  return ArchiveSalesCategoryUseCase(
    ref.watch(salesCategoryRepositoryProvider),
  );
});

final getSalesCategoriesUseCaseProvider =
    Provider<GetSalesCategoriesUseCase>((ref) {
  return GetSalesCategoriesUseCase(
    ref.watch(salesCategoryRepositoryProvider),
  );
});

