import 'package:venuebook/domain/entities/missed_day_notification.dart';

/// Contract for persisting and retrieving missed day notification entries.
abstract class MissedDayNotificationRepository {
  /// Returns all notification records regardless of dismissal state.
  Future<List<MissedDayNotification>> fetchAll();

  /// Returns only active (non-dismissed) notifications ordered by newest first.
  Future<List<MissedDayNotification>> fetchActive();

  /// Returns notifications (dismissed + active) within the supplied range.
  ///
  /// Dates are normalized to UTC day boundaries and compared inclusively.
  Future<List<MissedDayNotification>> fetchHistory({
    required DateTime start,
    required DateTime end,
  });

  /// Finds a notification by the normalized [missedDate] if present.
  Future<MissedDayNotification?> findByDate(DateTime missedDate);

  /// Creates or updates the supplied notification.
  Future<void> upsert(MissedDayNotification notification);

  /// Removes a notification for the supplied [missedDate] if it exists.
  Future<void> deleteByDate(DateTime missedDate);

  /// Marks a notification as dismissed and records a dismissal timestamp.
  Future<void> dismiss(String id);

  /// Restores a dismissed notification and clears the dismissal timestamp.
  Future<void> restore(String id);

  /// Dismisses all current notifications at once.
  Future<void> dismissAll();
}
