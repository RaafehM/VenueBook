import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/infrastructure/database/sqlite_backup_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('SqliteBackupRepository', () {
    late Database database;
    late SqliteBackupRepository repository;

    setUp(() async {
      database = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE backups (
                id TEXT PRIMARY KEY,
                backup_path TEXT NOT NULL,
                backup_date TEXT NOT NULL,
                file_size INTEGER,
                backup_type TEXT NOT NULL DEFAULT 'manual'
              );
            ''');
          },
        ),
      );
      repository = SqliteBackupRepository(database);
    });

    tearDown(() async {
      await database.close();
    });

    test('creates and fetches records', () async {
      final record = BackupRecord(
        id: 'b1',
        backupPath: '/tmp/b1.json',
        backupDate: DateTime.utc(2025, 1, 1),
        fileSize: 100,
        backupType: 'manual',
      );

      await repository.create(record);
      final fetched = await repository.fetchById('b1');

      expect(fetched, isNotNull);
      expect(fetched!.backupPath, '/tmp/b1.json');
    });

    test('fetches all ordered by date desc', () async {
      await repository.create(
        BackupRecord(
          id: 'b1',
          backupPath: '/tmp/b1.json',
          backupDate: DateTime.utc(2025, 1, 1),
          fileSize: 100,
        ),
      );
      await repository.create(
        BackupRecord(
          id: 'b2',
          backupPath: '/tmp/b2.json',
          backupDate: DateTime.utc(2025, 2, 1),
          fileSize: 100,
        ),
      );

      final backups = await repository.fetchAll();
      expect(backups, hasLength(2));
      expect(backups.first.id, 'b2');
    });

    test('fetchLatest returns newest entry', () async {
      await repository.create(
        BackupRecord(
          id: 'b1',
          backupPath: '/tmp/b1.json',
          backupDate: DateTime.utc(2025, 1, 1),
          fileSize: 100,
        ),
      );
      await repository.create(
        BackupRecord(
          id: 'b2',
          backupPath: '/tmp/b2.json',
          backupDate: DateTime.utc(2025, 3, 1),
          fileSize: 100,
        ),
      );

      final latest = await repository.fetchLatest();
      expect(latest, isNotNull);
      expect(latest!.id, 'b2');
    });

    test('delete removes row', () async {
      await repository.create(
        BackupRecord(
          id: 'b1',
          backupPath: '/tmp/b1.json',
          backupDate: DateTime.utc(2025, 1, 1),
          fileSize: 100,
        ),
      );

      await repository.delete('b1');
      final remaining = await repository.fetchAll();
      expect(remaining, isEmpty);
    });
  });
}
