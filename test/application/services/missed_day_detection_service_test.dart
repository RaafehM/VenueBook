import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/entities/missed_day_notification_settings.dart';
import 'package:venuebook/domain/entities/sale.dart';

import '../../support/in_memory_expense_repository.dart';
import '../../support/in_memory_missed_day_notification_repository.dart';
import '../../support/in_memory_sale_repository.dart';

void main() {
  group('MissedDayDetectionService', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryMissedDayNotificationRepository notificationRepository;
    late MissedDayDetectionService service;
    final referenceDate = DateTime.utc(2023, 11, 24, 12);
    var generated = 0;

    setUp(() {
      saleRepository = InMemorySaleRepository();
      expenseRepository = InMemoryExpenseRepository();
      notificationRepository = InMemoryMissedDayNotificationRepository();
      generated = 0;
      service = MissedDayDetectionService(
        saleRepository: saleRepository,
        expenseRepository: expenseRepository,
        notificationRepository: notificationRepository,
        idGenerator: () => 'notification-${generated++}',
        nowProvider: () => referenceDate,
      );
    });

    test('creates notifications for days missing sales or expenses', () async {
      await saleRepository.seed(
        _sale(
          id: 'sale-1',
          date: referenceDate.subtract(const Duration(days: 1)),
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-1',
          date: referenceDate.subtract(const Duration(days: 2)),
        ),
      );

      final result = await service.run(
        settings: const MissedDayNotificationSettings(lookbackDays: 3),
      );

      expect(result.isSuccess, true);
      final notifications = result.data!;
      expect(notifications, hasLength(3));
      final today = DateTime.utc(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
      );
      final minusOne = referenceDate.subtract(const Duration(days: 1));
      final minusTwo = referenceDate.subtract(const Duration(days: 2));
      final latest = notifications.firstWhere((n) => n.missedDate == today);
      expect(latest.missingSales, true);
      expect(latest.missingExpenses, true);

      final saleDay = notifications.firstWhere(
        (n) =>
            n.missedDate ==
            DateTime.utc(minusOne.year, minusOne.month, minusOne.day),
      );
      expect(saleDay.missingSales, false);
      expect(saleDay.missingExpenses, true);

      final expenseDay = notifications.firstWhere(
        (n) =>
            n.missedDate ==
            DateTime.utc(minusTwo.year, minusTwo.month, minusTwo.day),
      );
      expect(expenseDay.missingSales, true);
      expect(expenseDay.missingExpenses, false);
    });

    test('removes notifications once entries exist', () async {
      final missedDate = referenceDate;
      await notificationRepository.seed(
        MissedDayNotification(
          id: 'notification-1',
          missedDate: missedDate,
          missingSales: true,
          missingExpenses: true,
          createdAt: referenceDate.subtract(const Duration(days: 1)),
        ),
      );

      await saleRepository.seed(_sale(id: 'sale-fix', date: missedDate));
      await expenseRepository.seed(
        _expense(id: 'expense-fix', date: missedDate),
      );

      final result = await service.run(
        settings: const MissedDayNotificationSettings(lookbackDays: 1),
      );
      expect(result.isSuccess, true);
      expect(result.data, isEmpty);
      final all = await notificationRepository.fetchAll();
      expect(all, isEmpty);
    });

    test('retains dismissed state when regenerating entries', () async {
      final missedDate = referenceDate;
      await notificationRepository.seed(
        MissedDayNotification(
          id: 'notification-1',
          missedDate: missedDate,
          missingSales: true,
          missingExpenses: false,
          createdAt: referenceDate,
          isDismissed: true,
          dismissedAt: referenceDate,
        ),
      );

      final result = await service.run(
        settings: const MissedDayNotificationSettings(lookbackDays: 1),
      );
      expect(result.isSuccess, true);
      expect(result.data, isEmpty);
      final stored = await notificationRepository.fetchAll();
      expect(stored.single.isDismissed, isTrue);
      expect(stored.single.missingSales, isTrue);
    });

    test('skips detection entirely when disabled', () async {
      final result = await service.run(
        settings: const MissedDayNotificationSettings(isEnabled: false),
      );
      expect(result.isSuccess, isTrue);
      expect(result.data, isEmpty);
      final stored = await notificationRepository.fetchAll();
      expect(stored, isEmpty);
    });

    test('respects entry type toggles', () async {
      await saleRepository.seed(_sale(id: 's1', date: referenceDate));
      final expensesOnly = await service.run(
        settings: const MissedDayNotificationSettings(
          lookbackDays: 2,
          requireSales: false,
          requireExpenses: true,
        ),
      );
      expect(expensesOnly.isSuccess, isTrue);
      expect(expensesOnly.data!.first.missingSales, isFalse);
      expect(expensesOnly.data!.first.missingExpenses, isTrue);
    });

    test('retains notifications inside history window even if outside lookback',
        () async {
      final olderDate = referenceDate.subtract(const Duration(days: 7));
      await notificationRepository.seed(
        MissedDayNotification(
          id: 'old',
          missedDate: olderDate,
          missingSales: true,
          missingExpenses: true,
          createdAt: olderDate,
          isDismissed: true,
          dismissedAt: olderDate,
        ),
      );

      final result = await service.run(
        settings: const MissedDayNotificationSettings(
          lookbackDays: 3,
          historyRangeDays: 10,
        ),
      );

      expect(result.isSuccess, isTrue);
      final all = await notificationRepository.fetchAll();
      expect(all.where((n) => n.id == 'old'), isNotEmpty);
    });

    test('dismissNotification marks notification as dismissed', () async {
      await notificationRepository.seed(
        MissedDayNotification(
          id: 'n1',
          missedDate: referenceDate,
          missingSales: true,
          missingExpenses: true,
          createdAt: referenceDate,
        ),
      );

      final outcome = await service.dismissNotification('n1');
      expect(outcome.isSuccess, isTrue);
      final active = await notificationRepository.fetchActive();
      expect(active, isEmpty);
      final all = await notificationRepository.fetchAll();
      expect(all.single.id, 'n1');
      expect(all.single.isDismissed, isTrue);
      expect(all.single.dismissedAt, isNotNull);
    });

    test('restoreNotification reactivates entries', () async {
      await notificationRepository.seed(
        MissedDayNotification(
          id: 'n1',
          missedDate: referenceDate,
          missingSales: true,
          missingExpenses: true,
          createdAt: referenceDate,
          isDismissed: true,
          dismissedAt: referenceDate,
        ),
      );

      final outcome = await service.restoreNotification('n1');
      expect(outcome.isSuccess, isTrue);
      final active = await notificationRepository.fetchActive();
      expect(active.single.id, 'n1');
      expect(active.single.isDismissed, isFalse);
    });
  });
}

Sale _sale({required String id, required DateTime date}) {
  final timestamp = DateTime.utc(2023, 1, 1);
  return Sale(
    id: id,
    locationId: 'loc-1',
    amount: 100,
    categoryId: null,
    notes: null,
    transactionDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

Expense _expense({required String id, required DateTime date}) {
  final timestamp = DateTime.utc(2023, 1, 1);
  return Expense(
    id: id,
    locationId: 'loc-1',
    expenseTypeId: 'type',
    amount: 50,
    description: 'Test',
    transactionDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}
