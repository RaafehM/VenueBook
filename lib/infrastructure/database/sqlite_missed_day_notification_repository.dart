import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';

const _notificationsTable = 'missed_day_notifications';

/// SQLite-backed implementation of [MissedDayNotificationRepository].
class SqliteMissedDayNotificationRepository
    implements MissedDayNotificationRepository {
  SqliteMissedDayNotificationRepository(this._database);

  final Database _database;

  @override
  Future<void> deleteByDate(DateTime missedDate) async {
    await _database.delete(
      _notificationsTable,
      where: 'missed_date = ?',
      whereArgs: [_dateValue(missedDate)],
    );
  }

  @override
  Future<void> dismiss(String id) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.update(
      _notificationsTable,
      {'is_dismissed': 1, 'dismissed_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> dismissAll() async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.update(_notificationsTable, {
      'is_dismissed': 1,
      'dismissed_at': now,
    }, where: 'is_dismissed = 0');
  }

  @override
  Future<void> restore(String id) async {
    await _database.update(
      _notificationsTable,
      {'is_dismissed': 0, 'dismissed_at': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<MissedDayNotification>> fetchActive() async {
    final rows = await _database.query(
      _notificationsTable,
      where: 'is_dismissed = 0',
      orderBy: 'missed_date DESC',
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  @override
  Future<List<MissedDayNotification>> fetchHistory({
    required DateTime start,
    required DateTime end,
  }) async {
    final normalizedStart = _startOfDay(start);
    final normalizedEnd = _startOfDay(end);
    final rows = await _database.query(
      _notificationsTable,
      where: 'missed_date >= ? AND missed_date <= ?',
      whereArgs: [
        _dateValue(normalizedStart),
        _dateValue(normalizedEnd),
      ],
      orderBy: 'missed_date DESC',
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  @override
  Future<List<MissedDayNotification>> fetchAll() async {
    final rows = await _database.query(
      _notificationsTable,
      orderBy: 'missed_date DESC',
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  @override
  Future<MissedDayNotification?> findByDate(DateTime missedDate) async {
    final rows = await _database.query(
      _notificationsTable,
      where: 'missed_date = ?',
      whereArgs: [_dateValue(missedDate)],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _mapRow(rows.first);
  }

  @override
  Future<void> upsert(MissedDayNotification notification) async {
    await _database.insert(
      _notificationsTable,
      _toRow(notification),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  MissedDayNotification _mapRow(Map<String, Object?> row) {
    return MissedDayNotification(
      id: row['id'] as String,
      missedDate: DateTime.parse(row['missed_date'] as String),
      missingSales: _readBool(row['missing_sales']),
      missingExpenses: _readBool(row['missing_expenses']),
      isDismissed: _readBool(row['is_dismissed']),
      dismissedAt: row['dismissed_at'] != null
          ? DateTime.parse(row['dismissed_at'] as String)
          : null,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }

  Map<String, Object?> _toRow(MissedDayNotification notification) {
    return {
      'id': notification.id,
      'missed_date': _dateValue(notification.missedDate),
      'missing_sales': notification.missingSales ? 1 : 0,
      'missing_expenses': notification.missingExpenses ? 1 : 0,
      'is_dismissed': notification.isDismissed ? 1 : 0,
      'dismissed_at': notification.dismissedAt?.toIso8601String(),
      'created_at': notification.createdAt.toIso8601String(),
    };
  }

  String _dateValue(DateTime value) {
    final normalized = DateTime.utc(value.year, value.month, value.day);
    return normalized.toIso8601String();
  }

  DateTime _startOfDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  bool _readBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return false;
  }
}
