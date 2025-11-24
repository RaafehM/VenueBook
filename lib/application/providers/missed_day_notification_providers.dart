import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_missed_day_notification_repository.dart';

import 'expense_providers.dart';
import 'location_providers.dart';
import 'sale_providers.dart';

final missedDayNotificationRepositoryProvider =
    Provider<MissedDayNotificationRepository>((ref) {
      final database = ref.watch(databaseProvider);
      return SqliteMissedDayNotificationRepository(database);
    });

final missedDayDetectionServiceProvider = Provider<MissedDayDetectionService>((
  ref,
) {
  return MissedDayDetectionService(
    saleRepository: ref.watch(saleRepositoryProvider),
    expenseRepository: ref.watch(expenseRepositoryProvider),
    notificationRepository: ref.watch(missedDayNotificationRepositoryProvider),
  );
});
