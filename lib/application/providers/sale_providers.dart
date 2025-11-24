import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_sale_repository.dart';

import 'location_providers.dart';

final saleRepositoryProvider = Provider<SaleRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteSaleRepository(database);
});

final saleValidationProvider = Provider<SaleValidationService>((_) {
  return SaleValidationService();
});

final createSaleUseCaseProvider = Provider<CreateSaleUseCase>((ref) {
  return CreateSaleUseCase(
    ref.watch(saleRepositoryProvider),
    ref.watch(saleValidationProvider),
  );
});

final updateSaleUseCaseProvider = Provider<UpdateSaleUseCase>((ref) {
  return UpdateSaleUseCase(
    ref.watch(saleRepositoryProvider),
    ref.watch(saleValidationProvider),
  );
});

final deleteSaleUseCaseProvider = Provider<DeleteSaleUseCase>((ref) {
  return DeleteSaleUseCase(ref.watch(saleRepositoryProvider));
});

final getSalesByDateRangeUseCaseProvider = Provider<GetSalesByDateRangeUseCase>(
  (ref) {
    return GetSalesByDateRangeUseCase(ref.watch(saleRepositoryProvider));
  },
);

final getSalesByLocationUseCaseProvider = Provider<GetSalesByLocationUseCase>((
  ref,
) {
  return GetSalesByLocationUseCase(ref.watch(saleRepositoryProvider));
});
