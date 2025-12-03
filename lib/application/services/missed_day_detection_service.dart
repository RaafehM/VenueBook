import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/entities/missed_day_notification_settings.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';

/// Service that inspects recent days and records notifications for missing data.
class MissedDayDetectionService {
  MissedDayDetectionService({
    required this.saleRepository,
    required this.expenseRepository,
    required this.notificationRepository,
    String Function()? idGenerator,
    DateTime Function()? nowProvider,
  }) : _idGenerator = idGenerator ?? const Uuid().v4,
       _nowProvider = nowProvider ?? DateTime.now;

  final SaleRepository saleRepository;
  final ExpenseRepository expenseRepository;
  final MissedDayNotificationRepository notificationRepository;
  final String Function() _idGenerator;
  final DateTime Function() _nowProvider;

  Future<UseCaseResult<List<MissedDayNotification>>> run({
    MissedDayNotificationSettings? settings,
  }) async {
    final effectiveSettings = settings ?? const MissedDayNotificationSettings();
    final lookbackDays = effectiveSettings.lookbackDays;
    final historyDays = effectiveSettings.historyRangeDays;
    final retentionDays = historyDays > lookbackDays ? historyDays : lookbackDays;

    try {
      final reference = _nowProvider().toUtc();
      final detectionStart = _startOfDay(
        reference.subtract(Duration(days: lookbackDays - 1)),
      );
      final detectionEnd = _endOfDay(reference);
      final retentionBoundary = _startOfDay(
        reference.subtract(Duration(days: retentionDays - 1)),
      );
      final iterationEnd = _startOfDay(reference);

      final salesFuture = saleRepository.fetchByDateRange(
        start: detectionStart,
        end: detectionEnd,
      );
      final expensesFuture = expenseRepository.fetchByDateRange(
        start: detectionStart,
        end: detectionEnd,
      );
      final existingFuture = notificationRepository.fetchAll();

      final sales = await salesFuture;
      final expenses = await expensesFuture;
      final existing = await existingFuture;

      final salesDates = _datesWithEntries(
        sales.map((sale) => sale.transactionDate),
      );
      final expenseDates = _datesWithEntries(
        expenses.map((expense) => expense.transactionDate),
      );
      final existingByDate = {
        for (final notification in existing)
          _dateKey(notification.missedDate): notification,
      };

      final datesToDelete = <DateTime>{};
      for (final notification in existing) {
        if (notification.missedDate.isBefore(retentionBoundary)) {
          datesToDelete.add(notification.missedDate);
        }
      }

      var cursor = detectionStart;
      if (!effectiveSettings.isEnabled) {
        // When disabled we still clean up anything outside the retention window.
        await _cleanupObsoleteNotifications(retentionBoundary);
        return UseCaseResult.success(const []);
      }

      while (!cursor.isAfter(iterationEnd)) {
        final key = _dateKey(cursor);
        final missingSales =
            effectiveSettings.requireSales && !salesDates.contains(key);
        final missingExpenses =
            effectiveSettings.requireExpenses && !expenseDates.contains(key);
        final existingNotification = existingByDate[key];

        if (missingSales || missingExpenses) {
          final notification = existingNotification == null
              ? MissedDayNotification(
                  id: _idGenerator(),
                  missedDate: cursor,
                  missingSales: missingSales,
                  missingExpenses: missingExpenses,
                  createdAt: reference,
                )
              : existingNotification.copyWith(
                  missingSales: missingSales,
                  missingExpenses: missingExpenses,
                );
          await notificationRepository.upsert(notification);
        } else if (existingNotification != null) {
          datesToDelete.add(existingNotification.missedDate);
        }

        cursor = cursor.add(const Duration(days: 1));
      }

      for (final date in datesToDelete) {
        await notificationRepository.deleteByDate(date);
      }

      final active = await notificationRepository.fetchActive();
      return UseCaseResult.success(active);
    } catch (_) {
      return UseCaseResult.failure(
        'Unable to check for missed days. Please try again.',
      );
    }
  }

  Future<UseCaseResult<void>> dismissNotification(String id) async {
    try {
      await notificationRepository.dismiss(id);
      return UseCaseResult.success(null);
    } catch (_) {
      return UseCaseResult.failure(
        'Failed to dismiss notification. Please try again.',
      );
    }
  }

  Future<UseCaseResult<void>> restoreNotification(String id) async {
    try {
      await notificationRepository.restore(id);
      return UseCaseResult.success(null);
    } catch (_) {
      return UseCaseResult.failure(
        'Failed to restore notification. Please try again.',
      );
    }
  }

  Set<String> _datesWithEntries(Iterable<DateTime> dates) {
    return dates.map((date) => _dateKey(date)).toSet();
  }

  static DateTime _startOfDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  static DateTime _endOfDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day, 23, 59, 59, 999);

  String _dateKey(DateTime value) {
    final normalized = _startOfDay(value.toUtc());
    return normalized.toIso8601String();
  }

  Future<void> _cleanupObsoleteNotifications(DateTime threshold) async {
    final notifications = await notificationRepository.fetchAll();
    for (final notification in notifications) {
      if (notification.missedDate.isBefore(threshold)) {
        await notificationRepository.deleteByDate(notification.missedDate);
      }
    }
  }
}
