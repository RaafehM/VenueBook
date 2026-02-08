import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/controllers/missed_day_notification_history_controller.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';

import '../../support/in_memory_expense_repository.dart';
import '../../support/in_memory_missed_day_notification_repository.dart';
import '../../support/in_memory_sale_repository.dart';

void main() {
  group('MissedDayNotificationHistoryController', () {
    late InMemoryMissedDayNotificationRepository repository;
    late MissedDayDetectionService detectionService;
    late MissedDayNotificationHistoryController controller;
    final range = DateTimeRange(
      start: DateTime.utc(2023, 11, 1),
      end: DateTime.utc(2023, 11, 30),
    );

    Future<void> pumpController() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    setUp(() async {
      repository = InMemoryMissedDayNotificationRepository();
      detectionService = MissedDayDetectionService(
        saleRepository: InMemorySaleRepository(),
        expenseRepository: InMemoryExpenseRepository(),
        notificationRepository: repository,
      );
      controller = MissedDayNotificationHistoryController(
        repository: repository,
        detectionService: detectionService,
        initialRange: range,
      );
      await pumpController();
    });

    test('loads notification history for provided range', () async {
      await repository.seed(
        MissedDayNotification(
          id: 'history-1',
          missedDate: DateTime.utc(2023, 11, 15),
          missingSales: true,
          missingExpenses: false,
          createdAt: DateTime.utc(2023, 11, 16),
        ),
      );

      await controller.load();

      expect(controller.state.notifications, hasLength(1));
      expect(controller.state.notifications.first.id, 'history-1');
    });

    test('dismissNotification marks notification as dismissed', () async {
      await repository.seed(
        MissedDayNotification(
          id: 'active',
          missedDate: DateTime.utc(2023, 11, 20),
          missingSales: true,
          missingExpenses: true,
          createdAt: DateTime.utc(2023, 11, 21),
        ),
      );
      await controller.load();

      final result = await controller.dismissNotification('active');
      expect(result.isSuccess, isTrue);

      final active = await repository.fetchActive();
      expect(active, isEmpty);

      final all = await repository.fetchAll();
      expect(all.single.id, 'active');
      expect(all.single.isDismissed, isTrue);
      expect(all.single.dismissedAt, isNotNull);
    });

    test('restoreNotification reinstates dismissed entries', () async {
      await repository.seed(
        MissedDayNotification(
          id: 'dismissed',
          missedDate: DateTime.utc(2023, 11, 20),
          missingSales: true,
          missingExpenses: true,
          createdAt: DateTime.utc(2023, 11, 21),
          isDismissed: true,
          dismissedAt: DateTime.utc(2023, 11, 22),
        ),
      );

      final result = await controller.restoreNotification('dismissed');
      expect(result.isSuccess, isTrue);

      final active = await repository.fetchActive();
      expect(active.single.id, 'dismissed');
      expect(active.single.isDismissed, isFalse);
    });
  });
}

