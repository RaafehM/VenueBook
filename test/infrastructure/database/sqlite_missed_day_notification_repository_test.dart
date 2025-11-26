import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/infrastructure/database/sqlite_missed_day_notification_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteMissedDayNotificationRepository repository;

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE missed_day_notifications (
              id TEXT PRIMARY KEY,
              missed_date TEXT NOT NULL UNIQUE,
              missing_sales INTEGER NOT NULL DEFAULT 0,
              missing_expenses INTEGER NOT NULL DEFAULT 0,
              is_dismissed INTEGER NOT NULL DEFAULT 0,
              dismissed_at TEXT,
              created_at TEXT NOT NULL
            );
          ''');
        },
      ),
    );

    repository = SqliteMissedDayNotificationRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('upsert and fetchActive round trip', () async {
    final notification = _notification(
      id: 'n1',
      missedDate: DateTime.utc(2025, 11, 23),
    );
    await repository.upsert(notification);

    final active = await repository.fetchActive();
    expect(active, hasLength(1));
    expect(active.first.id, 'n1');

    final fetched = await repository.findByDate(notification.missedDate);
    expect(fetched, isNotNull);
  });

  test('dismiss and dismissAll mark rows as dismissed', () async {
    await repository.upsert(
      _notification(id: 'n1', missedDate: DateTime.utc(2025, 11, 20)),
    );
    await repository.upsert(
      _notification(id: 'n2', missedDate: DateTime.utc(2025, 11, 21)),
    );

    await repository.dismiss('n1');
    var active = await repository.fetchActive();
    expect(active.single.id, 'n2');

    await repository.dismissAll();
    active = await repository.fetchActive();
    expect(active, isEmpty);

    final all = await repository.fetchAll();
    expect(all.every((entry) => entry.isDismissed), isTrue);
  });

  test('deleteByDate removes records', () async {
    final missedDate = DateTime.utc(2025, 11, 22);
    await repository.upsert(_notification(id: 'n1', missedDate: missedDate));

    await repository.deleteByDate(missedDate);
    final all = await repository.fetchAll();
    expect(all, isEmpty);
  });

  test('fetchHistory returns notifications within range', () async {
    final start = DateTime.utc(2024, 11, 1);
    final end = DateTime.utc(2024, 11, 30);
    await repository.upsert(
      _notification(id: 'n1', missedDate: DateTime.utc(2024, 11, 5)),
    );
    await repository.upsert(
      _notification(
        id: 'n2',
        missedDate: DateTime.utc(2024, 11, 20),
        isDismissed: true,
      ),
    );
    await repository.upsert(
      _notification(id: 'n3', missedDate: DateTime.utc(2024, 12, 1)),
    );

    final history = await repository.fetchHistory(start: start, end: end);
    expect(history.map((n) => n.id), ['n2', 'n1']);
  });

  test('restore reactivates dismissed notifications', () async {
    await repository.upsert(
      _notification(
        id: 'n1',
        missedDate: DateTime.utc(2025, 11, 10),
        isDismissed: true,
      ),
    );

    await repository.restore('n1');
    final active = await repository.fetchActive();
    expect(active.single.id, 'n1');
    expect(active.single.isDismissed, isFalse);
  });
}

MissedDayNotification _notification({
  required String id,
  required DateTime missedDate,
  bool isDismissed = false,
}) {
  return MissedDayNotification(
    id: id,
    missedDate: missedDate,
    missingSales: true,
    missingExpenses: false,
    isDismissed: isDismissed,
    dismissedAt: isDismissed ? DateTime.utc(2025, 11, 21) : null,
    createdAt: DateTime.utc(2025, 11, 19),
  );
}
