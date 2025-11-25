import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';

import 'account_owner_providers.dart';
import 'expense_providers.dart';
import 'location_providers.dart';
import 'sale_providers.dart';

final profitCalculatorServiceProvider = Provider<ProfitCalculatorService>((
  ref,
) {
  return ProfitCalculatorService(
    saleRepository: ref.watch(saleRepositoryProvider),
    expenseRepository: ref.watch(expenseRepositoryProvider),
    ownerWithdrawalRepository: ref.watch(ownerWithdrawalRepositoryProvider),
    locationRepository: ref.watch(locationRepositoryProvider),
  );
});
