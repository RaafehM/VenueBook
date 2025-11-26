import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/controllers/missed_day_notification_history_controller.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_missed_day_notification_repository.dart';

import 'expense_providers.dart';
import 'location_providers.dart';
import 'notification_settings_providers.dart';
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

final missedDayNotificationHistoryControllerProvider = StateNotifierProvider
    .autoDispose<MissedDayNotificationHistoryController,
        MissedDayNotificationHistoryState>((ref) {
  final settings = ref.watch(notificationSettingsControllerProvider).settings;
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day)
      .subtract(Duration(days: settings.historyRangeDays - 1));
  final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
  return MissedDayNotificationHistoryController(
    repository: ref.watch(missedDayNotificationRepositoryProvider),
    detectionService: ref.watch(missedDayDetectionServiceProvider),
    initialRange: DateTimeRange(start: start, end: end),
  );
});
