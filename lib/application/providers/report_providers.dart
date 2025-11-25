import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/reports/location_report_use_case.dart';

import 'expense_providers.dart';
import 'location_providers.dart';
import 'sale_providers.dart';

final getLocationReportUseCaseProvider = Provider<GetLocationReportUseCase>((
  ref,
) {
  return GetLocationReportUseCase(
    ref.watch(locationRepositoryProvider),
    ref.watch(saleRepositoryProvider),
    ref.watch(expenseRepositoryProvider),
  );
});
