import 'package:meta/meta.dart';

/// Summary data returned after a backup file is created.
@immutable
class BackupSummary {
  const BackupSummary({
    required this.filePath,
    required this.fileSize,
    required this.createdAt,
    required this.metadata,
  });

  final String filePath;
  final int fileSize;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;
}

/// Abstraction for creating, restoring, and deleting local backups.
abstract class BackupService {
  Future<BackupSummary> createBackup({String backupType = 'manual'});

  Future<void> restoreFromFile(String filePath);

  Future<void> deleteBackupFile(String filePath);

  /// Ensures the backup directory exists and returns its path.
  /// This should be called on app startup to ensure the directory is available.
  Future<String> ensureBackupDirectory();

  /// Scans the backup directory for available backup files.
  /// Returns a list of file paths to valid backup files.
  Future<List<String>> scanBackupDirectory();
}
