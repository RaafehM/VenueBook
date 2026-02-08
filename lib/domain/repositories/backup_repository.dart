import '../entities/backup_record.dart';

/// Storage contract for persisted backup metadata.
abstract class BackupRepository {
  Future<BackupRecord> create(BackupRecord record);

  Future<List<BackupRecord>> fetchAll();

  Future<BackupRecord?> fetchById(String id);

  Future<BackupRecord?> fetchLatest();

  Future<void> delete(String id);
}
