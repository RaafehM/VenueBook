import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';

class InMemoryMissedDayNotificationRepository
    implements MissedDayNotificationRepository {
  final _entries = <String, MissedDayNotification>{};

  Future<void> seed(MissedDayNotification notification) async {
    _entries[_key(notification.missedDate)] = notification;
  }

  @override
  Future<void> deleteByDate(DateTime missedDate) async {
    _entries.remove(_key(missedDate));
  }

  @override
  Future<void> dismiss(String id) async {
    final entry = _entries.values.firstWhere(
      (notification) => notification.id == id,
      orElse: () => throw StateError('Notification $id not found'),
    );
    _entries[_key(entry.missedDate)] = entry.copyWith(
      isDismissed: true,
      dismissedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<void> dismissAll() async {
    final now = DateTime.now().toUtc();
    final keys = _entries.keys.toList();
    for (final key in keys) {
      final notification = _entries[key]!;
      _entries[key] = notification.copyWith(
        isDismissed: true,
        dismissedAt: now,
      );
    }
  }

  @override
  Future<List<MissedDayNotification>> fetchActive() async {
    return _entries.values.where((entry) => !entry.isDismissed).toList()
      ..sort((a, b) => b.missedDate.compareTo(a.missedDate));
  }

  @override
  Future<List<MissedDayNotification>> fetchAll() async {
    return _entries.values.toList()
      ..sort((a, b) => b.missedDate.compareTo(a.missedDate));
  }

  @override
  Future<List<MissedDayNotification>> fetchHistory({
    required DateTime start,
    required DateTime end,
  }) async {
    final normalizedStart = _normalize(start);
    final normalizedEnd = _normalize(end);
    return _entries.values
        .where(
          (entry) =>
              !entry.missedDate.isBefore(normalizedStart) &&
              !entry.missedDate.isAfter(normalizedEnd),
        )
        .toList()
      ..sort((a, b) => b.missedDate.compareTo(a.missedDate));
  }

  @override
  Future<MissedDayNotification?> findByDate(DateTime missedDate) async {
    return _entries[_key(missedDate)];
  }

  @override
  Future<void> upsert(MissedDayNotification notification) async {
    _entries[_key(notification.missedDate)] = notification;
  }

  @override
  Future<void> restore(String id) async {
    final entry = _entries.values.firstWhere(
      (notification) => notification.id == id,
      orElse: () => throw StateError('Notification $id not found'),
    );
    _entries[_key(entry.missedDate)] = entry.copyWith(
      isDismissed: false,
      dismissedAt: null,
    );
  }

  String _key(DateTime value) {
    final normalized = DateTime.utc(value.year, value.month, value.day);
    return normalized.toIso8601String();
  }

  DateTime _normalize(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
}
