import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/infrastructure/backup/json_backup_service.dart';
import 'package:venuebook/infrastructure/database/app_database.dart';

typedef DirectoryProvider = Future<Directory> Function();

/// SQLite-based backup service that creates backups by copying the database file directly.
///
/// This is more efficient than JSON export and allows for easier restore operations
/// since the backup is in the same format as the running database.
class SqliteBackupService implements BackupService {
  SqliteBackupService({
    required this.database,
    DirectoryProvider? documentsDirectoryProvider,
    DateTime Function()? nowProvider,
  })  : _documentsDirectoryProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
        _nowProvider = nowProvider ?? DateTime.now;

  final Database database;
  final DirectoryProvider _documentsDirectoryProvider;
  final DateTime Function() _nowProvider;

  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) async {
    try {
      final directoryPath = await ensureBackupDirectory();
      final timestamp = _nowProvider().toUtc();
      final safeTimestamp = timestamp
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final backupFile = File(
        p.join(directoryPath, 'venuebook-backup-$safeTimestamp.db'),
      );

      // Ensure database is initialized to get the path
      await AppDatabase.instance.database;
      
      // Get the current database path
      final dbPath = AppDatabase.instance.databasePath;
      if (dbPath == null) {
        throw BackupException('Database path not available');
      }

      final sourceFile = File(dbPath);
      if (!await sourceFile.exists()) {
        throw BackupException('Source database file not found');
      }

      // Copy the database file
      await sourceFile.copy(backupFile.path);
      final fileSize = await backupFile.length();

      // Verify the backup file exists and has content
      if (!await backupFile.exists() || fileSize == 0) {
        throw BackupException('Backup file creation failed');
      }

      final metadata = <String, dynamic>{
        'version': 1,
        'format': 'venuebook-sqlite',
        'exported_at': timestamp.toIso8601String(),
        'backup_type': backupType,
        'database_version': AppDatabase.dbVersion,
      };

      return BackupSummary(
        filePath: backupFile.path,
        fileSize: fileSize,
        createdAt: timestamp,
        metadata: metadata,
      );
    } catch (error) {
      throw BackupException('Failed to create backup file', error);
    }
  }

  @override
  Future<void> deleteBackupFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort deletion; swallow errors to keep UX simple.
    }
  }

  @override
  Future<void> restoreFromFile(String filePath) async {
    final backupFile = File(filePath);
    if (!await backupFile.exists()) {
      throw BackupException('Backup file not found');
    }

    // Verify it's a valid SQLite file by checking the header
    final bytes = await backupFile.readAsBytes();
    if (bytes.length < 16) {
      throw BackupException('Invalid backup file: file too small');
    }
    // SQLite files start with "SQLite format 3\000"
    final header = String.fromCharCodes(bytes.take(16));
    if (!header.startsWith('SQLite format 3')) {
      throw BackupException('Invalid backup file: not a SQLite database');
    }

    try {
      // Ensure database is initialized to get the path
      await AppDatabase.instance.database;
      
      final dbPath = AppDatabase.instance.databasePath;
      if (dbPath == null) {
        throw BackupException('Database path not available');
      }

      final currentDbFile = File(dbPath);

      // Close the current database connection
      await AppDatabase.instance.close();

      // Backup the current database (optional safety measure)
      if (await currentDbFile.exists()) {
        final backupPath = '$dbPath.pre-restore-backup';
        await currentDbFile.copy(backupPath);
      }

      // Replace the current database with the backup
      await backupFile.copy(dbPath);

      // Reopen the database connection
      await AppDatabase.instance.database;

      // Verify database integrity
      final db = await AppDatabase.instance.database;
      final result = await db.rawQuery('PRAGMA integrity_check');
      final integrityCheck = result.first.values.first as String;
      if (integrityCheck != 'ok') {
        throw BackupException('Database integrity check failed: $integrityCheck');
      }
    } catch (error) {
      if (error is BackupException) {
        rethrow;
      }
      throw BackupException('Failed to restore from backup', error);
    }
  }

  /// Ensures the backup directory exists, using a persistent location that
  /// survives app uninstall when possible.
  ///
  /// Tries locations in order:
  /// 1. Downloads directory (most persistent, survives uninstall)
  /// 2. External storage directories (Android/iOS)
  /// 3. Application documents directory (fallback)
  ///
  /// This method is idempotent and safe to call multiple times.
  @override
  Future<String> ensureBackupDirectory() async {
    Directory? directory;

    // Try Downloads directory first (most persistent, survives uninstall)
    try {
      directory = await getDownloadsDirectory();
    } catch (_) {
      // Downloads not available on this platform
    }

    // Fallback to external storage directories (Android/iOS)
    if (directory == null) {
      try {
        final externalDirs = await getExternalStorageDirectories();
        if (externalDirs != null && externalDirs.isNotEmpty) {
          // Use the first external storage directory
          directory = externalDirs.first;
        }
      } catch (_) {
        // External storage not available
      }
    }

    // Final fallback to application documents directory
    directory ??= await _documentsDirectoryProvider();

    // Create VenueBook/backups subdirectory for organization
    final backupDir = Directory(p.join(directory.path, 'VenueBook', 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir.path;
  }

  @override
  Future<List<String>> scanBackupDirectory() async {
    try {
      final backupDirPath = await ensureBackupDirectory();
      final backupDir = Directory(backupDirPath);
      
      if (!await backupDir.exists()) {
        return [];
      }

      final files = backupDir.listSync();
      final backupFiles = <String>[];

      for (final file in files) {
        if (file is! File) {
          continue;
        }

        final fileName = p.basename(file.path);
        // Check if it matches the backup naming pattern
        if (!fileName.startsWith('venuebook-backup-') || !fileName.endsWith('.db')) {
          continue;
        }

        // Validate it's a valid SQLite database
        try {
          final bytes = await file.readAsBytes();
          if (bytes.length < 16) {
            continue;
          }
          final header = String.fromCharCodes(bytes.take(16));
          if (header.startsWith('SQLite format 3')) {
            backupFiles.add(file.path);
          }
        } catch (_) {
          // Skip invalid files
          continue;
        }
      }

      // Sort by modification time (newest first)
      backupFiles.sort((a, b) {
        final fileA = File(a);
        final fileB = File(b);
        final statA = fileA.statSync();
        final statB = fileB.statSync();
        return statB.modified.compareTo(statA.modified);
      });

      return backupFiles;
    } catch (_) {
      // Return empty list on error
      return [];
    }
  }
}

